import 'package:supabase_flutter/supabase_flutter.dart';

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

  /// Username admin dari sesi tersimpan, atau null.
  String? get currentAdmin;

  /// Berbunyi saat sesi berakhir di luar tombol keluar.
  Stream<void> get signedOut;

  Future<String> signIn(String username, String password);
  Future<void> signOut();
  Future<void> changePassword(String current, String next);
  Future<void> saveScript(ScriptDraft draft, {String? id});
  Future<void> deleteScript(String id);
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
  String? get currentAdmin => _client.auth.currentUser?.email?.split('@').first;

  @override
  Stream<void> get signedOut => _client.auth.onAuthStateChange
      .where((state) => state.event == AuthChangeEvent.signedOut)
      .map((_) {});

  @override
  Future<String> signIn(String username, String password) => _guard(() async {
        final name = username.trim().toLowerCase();
        await _client.auth.signInWithPassword(email: '$name@$_emailDomain', password: password);
        final isAdmin = await _client.rpc<bool>('is_admin');
        if (!isAdmin) {
          await _client.auth.signOut();
          throw const HubException('Akun ini bukan admin');
        }
        return name;
      });

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<void> changePassword(String current, String next) => _guard(() async {
        final email = _client.auth.currentUser?.email;
        if (email == null) throw const HubException('Sesi berakhir, masuk kembali');
        try {
          await _client.auth.signInWithPassword(email: email, password: current);
        } on AuthException catch (e) {
          if (e.code == 'invalid_credentials') throw const HubException('Password lama salah');
          rethrow;
        }
        await _client.auth.updateUser(UserAttributes(password: next));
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

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on HubException {
      rethrow;
    } on AuthException catch (e) {
      throw HubException(switch (e.code) {
        'invalid_credentials' => 'Username atau password salah',
        'over_request_rate_limit' => 'Terlalu banyak percobaan, coba lagi nanti',
        'same_password' => 'Password baru harus berbeda',
        'weak_password' => 'Password terlalu lemah',
        _ => 'Autentikasi gagal, periksa koneksi',
      });
    } on PostgrestException catch (e) {
      throw HubException(e.code == '42501' ? 'Akses ditolak' : 'Server menolak permintaan');
    } catch (_) {
      throw const HubException('Tidak dapat terhubung ke server');
    }
  }
}
