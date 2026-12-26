import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../data/script.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/links.dart';

Future<void> showScriptDetail(BuildContext context, Script script) {
  return showGlassSheet<void>(
    context,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (script.imageUrl != null) ...[
          ScriptPreview(script.imageUrl!),
          const SizedBox(height: 16),
        ],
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
          Text(
            script.description,
            style: mutedStyle.copyWith(fontSize: 15, height: 1.5),
          ),
        ],
        const SizedBox(height: 24),
        GlassButton(
          label: 'Download',
          icon: CupertinoIcons.arrow_down_to_line,
          primary: true,
          onTap: () => openLink(context, script.downloadUrl),
        ),
        // Tautan file unggahan tidak disalin, hanya link dari luar.
        if (uploadedFile(script.downloadUrl) == null) ...[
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
      ],
    ),
  );
}
