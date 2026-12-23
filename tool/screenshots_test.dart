// Membuat tangkapan layar untuk README:
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samphub/app.dart';
import 'package:samphub/data/account.dart';
import 'package:samphub/data/store.dart';
import 'package:samphub/data/updates.dart';

import '../test/fake_repository.dart';

Future<void> _loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    int tab = 0,
    Account? account,
    String? tapText,
    bool first = false,
    String? newVersion,
  }) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 80, bottom: 40);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      SampHubApp(
        store: HubStore(FakeRepository(account: account)),
        updates: Updates(
          current: '1.0',
          client: MockClient(
            (_) async => newVersion == null
                ? http.Response('', 404)
                : http.Response(
                    '{"version":"$newVersion","notes":["Contoh catatan pembaruan","Perbaikan kecil"],'
                    '"url":"https://github.com/darzanmods-commits/SampHub/releases/download/a/b.apk"}',
                    200,
                  ),
          ),
        ),
        initialTab: tab,
      ),
    );
    await tester.pumpAndSettle();
    if (tapText != null) {
      await tester.tap(first ? find.text(tapText).first : find.text(tapText));
      await tester.pumpAndSettle();
    }
    // Decode gambar berjalan di luar fake async.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pumpAndSettle();
    await expectLater(find.byType(SampHubApp), matchesGoldenFile('../docs/screenshots/$name.png'));
  }

  testWidgets('beranda', (t) => shoot(t, 'beranda'));
  testWidgets('detail', (t) => shoot(t, 'detail', tapText: 'Auto Login'));
  testWidgets('login', (t) => shoot(t, 'login', tab: 1));
  testWidgets('dashboard', (t) => shoot(t, 'dashboard', tab: 1, account: const Account('admin', Role.admin)));
  testWidgets(
    'editor',
    (t) => shoot(t, 'editor', tab: 1, account: const Account('admin', Role.admin), tapText: 'Tambah script'),
  );
  testWidgets(
    'developer',
    (t) => shoot(
      t,
      'developer',
      tab: 1,
      account: const Account('Ravvion', Role.developer),
      tapText: 'Admin',
      first: true,
    ),
  );
  testWidgets('about', (t) => shoot(t, 'about', tab: 2));
  testWidgets('update', (t) => shoot(t, 'update', newVersion: '1.1'));
}
