import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samphub/app.dart';
import 'package:samphub/data/account.dart';
import 'package:samphub/data/script.dart';
import 'package:samphub/data/store.dart';

import 'fake_repository.dart';

Future<FakeRepository> pumpApp(WidgetTester tester, {Account? account, int tab = 0}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repository = FakeRepository(account: account);
  await tester.pumpWidget(SampHubApp(store: HubStore(repository), initialTab: tab));
  await tester.pumpAndSettle();
  return repository;
}

const _admin = Account('admin', Role.admin);
const _developer = Account('Ravvion', Role.developer);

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
    expect(find.text('Script'), findsNothing);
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
}
