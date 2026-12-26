import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'data/store.dart';
import 'data/updates.dart';
import 'screens/blocked_screen.dart';
import 'screens/google_sign_in_page.dart';
import 'screens/shell.dart';
import 'theme.dart';

class SampHubApp extends StatelessWidget {
  const SampHubApp({super.key, required this.store, required this.updates, this.initialTab = 0});

  final HubStore store;
  final Updates updates;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'SampHub',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      // Menutupi semua halaman dan sheet saat perangkat diblokir.
      builder: (context, child) => BlockedGate(store: store, child: child!),
      home: _Entry(store: store, updates: updates, initialTab: initialTab),
    );
  }
}

/// Gerbang login: isi aplikasi hanya ditampilkan setelah masuk dengan Google.
class _Entry extends StatelessWidget {
  const _Entry({required this.store, required this.updates, required this.initialTab});

  final HubStore store;
  final Updates updates;
  final int initialTab;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      if (store.signedIn) return Shell(store: store, updates: updates, initialTab: initialTab);
      if (store.loading) return const Center(child: CupertinoActivityIndicator(radius: 16));
      return GoogleSignInScreen(store: store);
    },
  );
}
