import 'package:samphub/data/repository.dart';
import 'package:samphub/data/script.dart';

class FakeRepository implements HubRepository {
  FakeRepository({this.currentAdmin, List<Script>? scripts}) : scripts = scripts ?? sampleScripts();

  List<Script> scripts;

  @override
  String? currentAdmin;

  @override
  Stream<void> get signedOut => const Stream.empty();

  @override
  Future<List<Script>> fetchScripts() async => List.of(scripts);

  @override
  Future<String> signIn(String username, String password) async {
    if (password != 'rahasia123') throw const HubException('Username atau password salah');
    return currentAdmin = username;
  }

  @override
  Future<void> signOut() async => currentAdmin = null;

  @override
  Future<void> changePassword(String current, String next) async {}

  @override
  Future<void> saveScript(ScriptDraft draft, {String? id}) async {
    scripts = [
      Script(
        id: id ?? 'baru',
        title: draft.title,
        description: draft.description,
        category: draft.category,
        downloadUrl: draft.downloadUrl,
        createdAt: DateTime(2026, 12, 23),
      ),
      ...scripts.where((s) => s.id != id),
    ];
  }

  @override
  Future<void> deleteScript(String id) async => scripts = scripts.where((s) => s.id != id).toList();
}

/// Data contoh, hanya untuk pengujian dan tangkapan layar.
List<Script> sampleScripts() => [
      for (final (i, item) in const [
        ('Auto Login', 'Masuk server otomatis dengan akun tersimpan.', ScriptCategory.monetloader),
        ('Speedometer HD', 'Indikator kecepatan dan kondisi kendaraan.', ScriptCategory.cleo),
        ('AML Fix Crash', 'Perbaikan crash saat memuat tekstur.', ScriptCategory.aml),
      ].indexed)
        Script(
          id: '$i',
          title: item.$1,
          description: item.$2,
          category: item.$3,
          downloadUrl: 'https://example.com/file$i.zip',
          createdAt: DateTime(2026, 12, 20 - i),
        ),
    ];
