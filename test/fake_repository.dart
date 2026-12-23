import 'package:samphub/data/account.dart';
import 'package:samphub/data/device.dart';
import 'package:samphub/data/repository.dart';
import 'package:samphub/data/script.dart';

class FakeRepository implements HubRepository {
  FakeRepository({this.account, List<Script>? scripts}) : scripts = scripts ?? sampleScripts();

  List<Script> scripts;
  Account? account;
  List<AdminEntry> admins = const [
    AdminEntry(id: 'a1', username: 'budi', password: 'contoh123'),
    AdminEntry(id: 'a2', username: 'sari.mod', password: 'contoh456'),
  ];

  @override
  Stream<void> get signedOut => const Stream.empty();

  @override
  Future<Account?> currentAccount() async => account;

  @override
  Future<List<Script>> fetchScripts() async => List.of(scripts);

  @override
  Future<Account> signIn(String username, String password) async {
    if (password != 'rahasia123') throw const HubException('Username atau password salah');
    return account = Account(username, Role.admin);
  }

  @override
  Future<void> signOut() async => account = null;

  @override
  Future<void> updateAccount({required String current, required String username, String? password}) async {
    if (current != 'rahasia123') throw const HubException('Password saat ini salah');
    account = Account(username, account!.role);
  }

  @override
  Future<List<AdminEntry>> fetchAdmins() async => List.of(admins);

  @override
  Future<void> createAdmin(String username, String password) async =>
      admins = [AdminEntry(id: username, username: username, password: password), ...admins];

  @override
  Future<void> deleteAdmin(String id) async => admins = admins.where((a) => a.id != id).toList();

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

  final removed = <String>[];

  @override
  Future<String> uploadFile(PickedFile file) async => '${uploadPrefix}1/${safeFileName(file.name)}?download=';

  @override
  Future<void> removeFile(String url) async => removed.add(url);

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
