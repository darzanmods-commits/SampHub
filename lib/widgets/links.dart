import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/script.dart';
import 'common.dart';

/// Membuka tautan http/https di aplikasi luar.
Future<void> openLink(BuildContext context, String link) async {
  final uri = parseDownloadUrl(link);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
  }
  if (!opened && context.mounted) {
    showToast(context, 'Tautan tidak bisa dibuka');
  }
}
