import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samphub/app.dart';
import 'package:samphub/data/account.dart';
import 'package:samphub/data/device.dart';
import 'package:samphub/data/script.dart';
import 'package:samphub/data/store.dart';
import 'package:samphub/data/updates.dart';

import 'fake_repository.dart';

Future<FakeRepository> pumpApp(
  WidgetTester tester, {
  Account? account,
  int tab = 0,
  Updates? updates,
  String? blocked,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repository = FakeRepository(account: account)..blockedReason = blocked;
  final store = HubStore(repository, device: MemoryDevice(id: 'abc123def456'));
  await tester.pumpWidget(SampHubApp(store: store, updates: updates ?? fakeUpdates(), initialTab: tab));
  await tester.pumpAndSettle();
  return repository;
}

const _admin = Account('admin', Role.admin);
const _developer = Account('Ravvion', Role.developer);

/// Tanpa [version], server menjawab belum ada rilis.
Updates fakeUpdates({String? version, List<String> notes = const []}) => Updates(
  current: '1.0',
  client: MockClient((_) async {
    if (version == null) return http.Response('', 404);
    return http.Response(
      jsonEncode({
        'version': version,
        'notes': notes,
        'url': 'https://github.com/darzanmods-commits/SampHub/releases/download/v$version/SampHub.apk',
      }),
      200,
    );
  }),
);

class FakeFiles implements DeviceFiles {
  FakeFiles(this.dir);

  final String dir;
  bool allowed = true;
  String? installed;

  @override
  Future<PickedFile?> pick({bool image = false}) async => null;

  @override
  Future<String> updatesDir() async => dir;

  @override
  Future<bool> install(String path) async {
    if (allowed) installed = path;
    return allowed;
  }
}

Finder field(String placeholder) =>
    find.byWidgetPredicate((w) => w is CupertinoTextField && w.placeholder == placeholder);

void main() {
  test('hanya menerima tautan http dan https', () {
    expect(parseDownloadUrl('https://mediafire.com/a.zip'), isNotNull);
    expect(parseDownloadUrl('  http://a.id/x '), isNotNull);
    expect(parseDownloadUrl('javascript:alert(1)'), isNull);
    expect(parseDownloadUrl('mediafire.com/a'), isNull);
    expect(parseDownloadUrl('https://a b.com'), isNull);
  });

  testWidgets('pencarian dan kategori menyaring daftar', (tester) async {
    await pumpApp(tester);
    expect(find.text('Auto Login'), findsOneWidget);
    expect(find.text('AML Fix Crash'), findsOneWidget);

    await tester.enterText(field('Cari script'), 'speedo');
    await tester.pumpAndSettle();
    expect(find.text('Speedometer HD'), findsOneWidget);
    expect(find.text('Auto Login'), findsNothing);

    await tester.enterText(field('Cari script'), '');
    // 'AML' pertama adalah segmen kategori.
    await tester.tap(find.text('AML').first);
    await tester.pumpAndSettle();
    expect(find.text('AML Fix Crash'), findsOneWidget);
    expect(find.text('Speedometer HD'), findsNothing);
  });

  testWidgets('detail menampilkan tombol download', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Auto Login'));
    await tester.pumpAndSettle();
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Salin tautan'), findsOneWidget);
  });

  testWidgets('login salah ditolak, login benar membuka dashboard', (tester) async {
    await pumpApp(tester, tab: 1);
    await tester.enterText(field('Username'), 'admin');
    await tester.enterText(field('Password'), 'salah');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Username atau password salah'), findsOneWidget);

    await tester.enterText(field('Password'), 'rahasia123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('admin menambah script', (tester) async {
    final repository = await pumpApp(tester, account: _admin, tab: 1);
    await tester.tap(find.text('Tambah script'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Judul'), 'Script Uji');
    await tester.enterText(field('Link download'), 'https://example.com/uji.zip');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(repository.scripts.first.title, 'Script Uji');
    expect(find.text('Dashboard'), findsOneWidget);
    // Biarkan timer toast selesai.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('admin tidak melihat daftar akun', (tester) async {
    await pumpApp(tester, account: _admin, tab: 1);
    expect(find.text('Tambah script'), findsOneWidget);
    expect(find.text('admin · Admin'), findsOneWidget);
    expect(find.text('budi'), findsNothing);
    expect(find.text('Pengumuman'), findsOneWidget);
    expect(find.text('Perangkat'), findsNothing);
  });

  testWidgets('developer melihat, membuat, dan menghapus admin', (tester) async {
    final repository = await pumpApp(tester, account: _developer, tab: 1);
    // 'Admin' juga label tab bawah; yang pertama adalah segmen dashboard.
    await tester.tap(find.text('Admin').first);
    await tester.pumpAndSettle();
    expect(find.text('budi'), findsOneWidget);
    expect(find.text('contoh123'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Tampilkan password').first);
    await tester.pumpAndSettle();
    expect(find.text('contoh123'), findsOneWidget);

    await tester.tap(find.text('Tambah admin'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Username'), 'Joko');
    await tester.enterText(field('Password'), 'joko.123');
    await tester.tap(find.text('Buat akun'));
    await tester.pumpAndSettle();
    expect(repository.admins.first.username, 'Joko');
    expect(find.text('Joko'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.bySemanticsLabel('Hapus').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Hapus'));
    await tester.pumpAndSettle();
    expect(repository.admins.map((a) => a.username), isNot(contains('Joko')));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('akun bisa mengganti username sendiri', (tester) async {
    final repository = await pumpApp(tester, account: _admin, tab: 1);
    await tester.tap(find.bySemanticsLabel('Akun saya'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Username'), 'admin.baru');
    await tester.enterText(field('Password saat ini'), 'rahasia123');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(repository.account!.username, 'admin.baru');
    expect(find.text('admin.baru · Admin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  test('aturan username dan password', () {
    expect(usernameError('Ravvion'), isNull);
    expect(usernameError('a..b'), isNotNull);
    expect(usernameError('ab'), isNotNull);
    expect(passwordError('12345'), isNotNull);
    expect(passwordError('123456'), isNull);
  });

  testWidgets('halaman About menampilkan pembuat, versi, dan komunitas', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Ravvion'), findsOneWidget);
    expect(find.text('Discord'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Versi 1.0', skipOffstage: false), findsOneWidget);
    expect(find.text('Sudah versi terbaru', skipOffstage: false), findsOneWidget);
  });

  testWidgets('versi baru memunculkan pop up beserta catatannya', (tester) async {
    await pumpApp(
      tester,
      updates: fakeUpdates(version: '1.1', notes: ['Perbaikan pencarian']),
    );
    expect(find.text('Pembaruan tersedia'), findsOneWidget);
    expect(find.text('Perbaikan pencarian'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan tersedia'), findsNothing);
  });

  testWidgets('pop up muncul lagi saat aplikasi dibuka kembali', (tester) async {
    await pumpApp(tester, updates: fakeUpdates(version: '1.1'));
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan tersedia'), findsNothing);

    Future<void> leaveAndReturn() async {
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
    }

    await leaveAndReturn();
    expect(find.text('Pembaruan tersedia'), findsOneWidget);

    // Kembali lagi tanpa menutupnya tidak menumpuk pop up.
    await leaveAndReturn();
    expect(find.text('Pembaruan tersedia'), findsOneWidget);
  });

  testWidgets('versi yang sama tidak memunculkan pop up', (tester) async {
    await pumpApp(tester, updates: fakeUpdates(version: '1.0'));
    expect(find.text('Pembaruan tersedia'), findsNothing);
  });

  test('pembaruan diunduh di aplikasi lalu dipasang', () async {
    final temp = await Directory.systemTemp.createTemp();
    addTearDown(() => temp.delete(recursive: true));
    final files = FakeFiles('${temp.path}/updates');
    var downloads = 0;
    final updates = Updates(
      current: '1.0',
      files: files,
      client: MockClient((request) async {
        if (request.url.path.endsWith('update.json')) {
          return http.Response(
            jsonEncode({
              'version': '1.1',
              'notes': <String>[],
              'url': 'https://github.com/darzanmods-commits/SampHub/releases/download/v1.1/SampHub.apk',
            }),
            200,
          );
        }
        downloads++;
        return http.Response('isi apk', 200);
      }),
    );
    await updates.check();

    // Izin memasang belum ada.
    files.allowed = false;
    await updates.downloadAndInstall();
    expect(updates.downloaded, isTrue);
    expect(updates.problem, isNotNull);

    // Setelah diizinkan, APK yang sama dipasang tanpa mengunduh ulang.
    files.allowed = true;
    await updates.downloadAndInstall();
    expect(updates.problem, isNull);
    expect(File(files.installed!).readAsStringSync(), 'isi apk');
    expect(downloads, 1);
  });

  test('file unggahan menggantikan link dan dibersihkan saat dihapus', () async {
    final repository = FakeRepository();
    final store = HubStore(repository);
    addTearDown(store.dispose);
    await store.refresh();

    const draft = ScriptDraft(title: 'Uji', description: '', category: ScriptCategory.cleo, downloadUrl: '');
    await store.save(
      draft,
      file: const PickedFile(path: '/tmp/a', name: 'mod saya.cs', size: 10),
    );
    final url = store.scripts.first.downloadUrl;
    expect(uploadedFile(url), (bucket: 'scripts', path: '1/mod_saya.cs'));

    await store.delete('baru');
    expect(repository.removed, [url]);
  });

  testWidgets('admin mengirim pengumuman yang muncul di inbox', (tester) async {
    final repository = await pumpApp(tester, account: _admin, tab: 1);
    await tester.tap(find.text('Pengumuman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat pengumuman'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Judul'), 'Server baru');
    await tester.ensureVisible(find.text('Kirim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    expect(
      repository.announcements.single.expiresAt.difference(repository.announcements.single.createdAt).inDays,
      3,
    );
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Inbox'));
    await tester.pumpAndSettle();
    expect(find.text('Server baru'), findsWidgets);
  });

  testWidgets('perangkat yang diblokir melihat alasan dan bisa dipulihkan', (tester) async {
    final repository = await pumpApp(tester, blocked: 'Menyebarkan ulang file');
    expect(find.text('Akses diblokir'), findsOneWidget);
    expect(find.text('Menyebarkan ulang file'), findsOneWidget);

    repository.blockedReason = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Akses diblokir'), findsNothing);
  });

  testWidgets('developer memblokir dan memulihkan perangkat', (tester) async {
    final repository = await pumpApp(tester, account: _developer, tab: 1);
    await tester.tap(find.text('Perangkat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blokir'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Alasan, akan dilihat pengguna'), 'Spam');
    await tester.ensureVisible(find.text('Blokir').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blokir').last);
    await tester.pumpAndSettle();
    expect(repository.devices.single.reason, 'Spam');
    await tester.pump(const Duration(seconds: 3));

    await tester.ensureVisible(find.text('Pulihkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pulihkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CupertinoDialogAction, 'Pulihkan'));
    await tester.pumpAndSettle();
    expect(repository.devices.single.blocked, isFalse);
    await tester.pump(const Duration(seconds: 3));
  });

  test('perbandingan versi dan sumber unduhan', () {
    expect(isNewerVersion('1.10', '1.9'), isTrue);
    expect(isNewerVersion('1.0', '1.0'), isFalse);
    expect(isNewerVersion('1.0.1', '1.0'), isTrue);
    expect(UpdateInfo.tryParse('{"version":"9","notes":[],"url":"https://evil.example/a.apk"}'), isNull);
  });
}
