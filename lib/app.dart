import 'package:cupertino_ui/cupertino_ui.dart';

import 'data/store.dart';
import 'screens/shell.dart';
import 'theme.dart';

class SampHubApp extends StatelessWidget {
  const SampHubApp({super.key, required this.store, this.initialTab = 0});

  final HubStore store;
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'SampHub',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: Shell(store: store, initialTab: initialTab),
    );
  }
}
