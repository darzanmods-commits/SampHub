import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/script.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

Future<void> showScriptDetail(BuildContext context, Script script) {
  return showGlassSheet<void>(
    context,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CategoryTag(script.category),
            const SizedBox(width: 10),
            Text(formatDate(script.createdAt), style: captionStyle),
          ],
        ),
        const SizedBox(height: 14),
        Text(script.title, style: headingStyle),
        if (script.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(script.description, style: mutedStyle.copyWith(fontSize: 15, height: 1.5)),
        ],
        const SizedBox(height: 24),
        GlassButton(
          label: 'Download',
          icon: CupertinoIcons.arrow_down_to_line,
          primary: true,
          onTap: () => _download(context, script.downloadUrl),
        ),
        const SizedBox(height: 10),
        GlassButton(
          label: 'Salin tautan',
          icon: CupertinoIcons.link,
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: script.downloadUrl));
            if (context.mounted) showToast(context, 'Tautan disalin');
          },
        ),
      ],
    ),
  );
}

Future<void> _download(BuildContext context, String link) async {
  final uri = parseDownloadUrl(link);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
  }
  if (!opened && context.mounted) showToast(context, 'Tautan tidak bisa dibuka');
}
