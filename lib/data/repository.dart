import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'account.dart';
import 'community.dart';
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

  /// Mengunggah foto preview.
  Future<String> uploadImage(PickedFile file);

  /// Menghapus file unggahan yang tidak dipakai lagi. Tautan luar diabaikan.
  Future<void> removeFile(String url);

  /// Mencatat perangkat. Mengembalikan alasan jika diblokir, atau null.
  Future<String?> checkIn({required String id, required String model, required String version});

  // Khusus developer.
  Future<List<DeviceEntry>> fetchDevices();

  /// [reason] null memulihkan akses.
  Future<void> setDeviceBlock(String id, String? reason);

  Future<List<Announcement>> fetchAnnouncements();
  Future<void> postAnnouncement(String title, String description, int hours);
  Future<void> deleteAnnouncement(String id);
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
  Future<String> uploadFile(PickedFile file) async {
    // ?download membuat browser menyimpan file, bukan menampilkannya.
    return '${await _upload('scripts', file, 'application/octet-stream')}?download=';
  }

  @override
  Future<String> uploadImage(PickedFile file) {
    final type = switch (file.name.split('.').last.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    return _upload('previews', file, type);
  }

  Future<String> _upload(String bucket, PickedFile file, String type) => _guard(() async {
    final path = '${DateTime.now().microsecondsSinceEpoch}/${safeFileName(file.name)}';
    await _client.storage
        .from(bucket)
        .upload(path, File(file.path), fileOptions: FileOptions(contentType: type));
    return '$storagePrefix$bucket/$path';
  });

  @override
  Future<void> removeFile(String url) => _guard(() async {
    final file = uploadedFile(url);
    if (file == null) return;
    final column = file.bucket == 'scripts' ? 'download_url' : 'image_url';
    final used = await _client.from('scripts').select('id').eq(column, url).limit(1);
    if (used.isEmpty) await _client.storage.from(file.bucket).remove([file.path]);
  });

  @override
  Future<String?> checkIn({required String id, required String model, required String version}) => _guard(
    () => _client.rpc<String?>('check_in', params: {'p_device': id, 'p_model': model, 'p_version': version}),
  );

  @override
  Future<List<DeviceEntry>> fetchDevices() => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('list_devices');
    return [for (final row in rows) DeviceEntry.fromJson(row as Map<String, dynamic>)];
  });

  @override
  Future<void> setDeviceBlock(String id, String? reason) => _guard(() async {
    await _client.rpc<void>('set_device_block', params: {'p_id': id, 'p_reason': reason});
  });

  @override
  Future<List<Announcement>> fetchAnnouncements() => _guard(() async {
    final rows = await _client.from('announcements').select().order('created_at', ascending: false);
    return rows.map(Announcement.fromJson).toList();
  });

  @override
  Future<void> postAnnouncement(String title, String description, int hours) => _guard(() async {
    await _client.rpc<void>(
      'post_announcement',
      params: {'p_title': title, 'p_description': description, 'p_hours': hours},
    );
  });

  @override
  Future<void> deleteAnnouncement(String id) => _guard(() async {
    final rows = await _client.from('announcements').delete().eq('id', id).select('id');
    if (rows.isEmpty) throw const HubException('Pengumuman tidak bisa dihapus');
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
        'own_device' => 'Perangkat developer tidak bisa diblokir',
        'invalid_reason' => 'Alasan wajib diisi',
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
