import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'account.dart';
import 'device.dart';
import 'script.dart';

/// Pesan kesalahan yang aman ditampilkan ke pengguna.
class HubException implements Exception {
  const HubException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class HubRepository {
  Future<List<Script>> fetchScripts();

  /// Akun dari sesi tersimpan, atau null. Sesi akun yang sudah dihapus diakhiri.
  Future<Account?> currentAccount();

  /// Berbunyi saat sesi berakhir di luar tombol keluar.
  Stream<void> get signedOut;

  Future<Account> signIn(String username, String password);
  Future<void> signOut();

  /// Ganti username dan, bila [password] diisi, password akun sendiri.
  Future<void> updateAccount({required String current, required String username, String? password});

  // Khusus developer.
  Future<List<AdminEntry>> fetchAdmins();
  Future<void> createAdmin(String username, String password);
  Future<void> deleteAdmin(String id);

  Future<void> saveScript(ScriptDraft draft, {String? id});
  Future<void> deleteScript(String id);

  /// Mengunggah file dan mengembalikan tautan unduhannya.
  Future<String> uploadFile(PickedFile file);

  /// Menghapus file unggahan yang tidak dipakai lagi. Tautan luar diabaikan.
  Future<void> removeFile(String url);
}

/// Supabase Auth berbasis email, jadi username dipetakan ke email internal.
const _emailDomain = 'admin.samphub.app';

class SupabaseHubRepository implements HubRepository {
  SupabaseHubRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Script>> fetchScripts() => _guard(() async {
    final rows = await _client.from('scripts').select().order('created_at', ascending: false);
    return rows.map(Script.fromJson).toList();
  });

  @override
  Future<Account?> currentAccount() => _guard(() async {
    if (_client.auth.currentSession == null) return null;
    final account = await _myAccount();
    if (account == null) await _client.auth.signOut();
    return account;
  });

  Future<Account?> _myAccount() async {
    final rows = await _client.rpc<List<dynamic>>('my_account');
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return Account(row['username'] as String, Role.values.byName(row['role'] as String));
  }

  @override
  Stream<void> get signedOut =>
      _client.auth.onAuthStateChange.where((state) => state.event == AuthChangeEvent.signedOut).map((_) {});

  @override
  Future<Account> signIn(String username, String password) => _guard(() async {
    final email = '${username.trim().toLowerCase()}@$_emailDomain';
    await _client.auth.signInWithPassword(email: email, password: password);
    final account = await _myAccount();
    if (account == null) {
      await _client.auth.signOut();
      throw const HubException('Akun tidak memiliki akses');
    }
    return account;
  });

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<void> updateAccount({required String current, required String username, String? password}) =>
      _guard(() async {
        await _client.rpc<void>(
          'change_my_account',
          params: {'p_current': current, 'p_username': username, 'p_password': password},
        );
      });

  @override
  Future<List<AdminEntry>> fetchAdmins() => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('list_admins');
    return [for (final row in rows) AdminEntry.fromJson(row as Map<String, dynamic>)];
  });

  @override
  Future<void> createAdmin(String username, String password) => _guard(() async {
    await _client.rpc<void>('create_admin', params: {'p_username': username, 'p_password': password});
  });

  @override
  Future<void> deleteAdmin(String id) => _guard(() async {
    await _client.rpc<void>('delete_admin', params: {'p_id': id});
  });

  @override
  Future<void> saveScript(ScriptDraft draft, {String? id}) => _guard(() async {
    final table = _client.from('scripts');
    final rows = id == null
        ? await table.insert(draft.toJson()).select('id')
        : await table.update(draft.toJson()).eq('id', id).select('id');
    if (rows.isEmpty) throw const HubException('Perubahan ditolak');
  });

  @override
  Future<void> deleteScript(String id) => _guard(() async {
    // RLS tidak melempar error saat menolak, jadi cek baris yang terhapus.
    final rows = await _client.from('scripts').delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const HubException('Script tidak bisa dihapus');
  });

  @override
  Future<String> uploadFile(PickedFile file) => _guard(() async {
    final bucket = _client.storage.from('scripts');
    final path = '${DateTime.now().microsecondsSinceEpoch}/${safeFileName(file.name)}';
    await bucket.upload(
      path,
      File(file.path),
      fileOptions: const FileOptions(contentType: 'application/octet-stream'),
    );
    // ?download membuat browser menyimpan file, bukan menampilkannya.
    return '$uploadPrefix$path?download=';
  });

  @override
  Future<void> removeFile(String url) => _guard(() async {
    final path = uploadedPath(url);
    if (path == null) return;
    final used = await _client.from('scripts').select('id').eq('download_url', url).limit(1);
    if (used.isEmpty) await _client.storage.from('scripts').remove([path]);
  });

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on HubException {
      rethrow;
    } on AuthException catch (e) {
      throw HubException(switch (e.code) {
        'invalid_credentials' => 'Username atau password salah',
        'over_request_rate_limit' => 'Terlalu banyak percobaan, coba lagi nanti',
        _ => 'Autentikasi gagal, periksa koneksi',
      });
    } on PostgrestException catch (e) {
      throw HubException(switch (e.message) {
        'wrong_password' => 'Password saat ini salah',
        'username_taken' => 'Username sudah dipakai',
        'invalid_username' => 'Username tidak valid',
        'invalid_password' => 'Password tidak valid',
        'not_found' => 'Akun tidak ditemukan',
        'forbidden' => 'Akses ditolak',
        _ => e.code == '42501' ? 'Akses ditolak' : 'Server menolak permintaan',
      });
    } on StorageException catch (e) {
      throw HubException(switch (e.statusCode) {
        '413' => 'File terlalu besar, maksimal 50 MB',
        '401' || '403' => 'Akses ditolak',
        _ => 'Gagal mengunggah file',
      });
    } catch (_) {
      throw const HubException('Tidak dapat terhubung ke server');
    }
  }
}
