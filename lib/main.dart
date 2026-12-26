import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config.dart';
import 'data/device.dart';
import 'data/repository.dart';
import 'data/store.dart';
import 'data/updates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0x00000000),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  const device = AndroidDevice();
  final identity = await device.identity();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
    // Dipakai server untuk menolak perangkat yang diblokir.
    headers: {if (identity != null) 'x-device-id': identity.id},
  );
  final store = HubStore(
    SupabaseHubRepository(Supabase.instance.client),
    device: device,
  );
  runApp(SampHubApp(store: store, updates: Updates()));
}
