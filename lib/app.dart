import 'package:cupertino_ui/cupertino_ui.dart';

import 'data/store.dart';
import 'data/updates.dart';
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
      home: Shell(store: store, updates: updates, initialTab: initialTab),
    );
  }
}
