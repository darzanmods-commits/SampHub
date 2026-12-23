import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/updates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/links.dart';

/// Pop up versi baru beserta daftar perubahannya.
Future<void> showUpdateSheet(BuildContext context, UpdateInfo update) {
  return showGlassSheet<void>(
    context,
    builder: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Logo(size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pembaruan tersedia', style: headingStyle),
                  Text('Versi ${update.version}', style: mutedStyle),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Yang baru', style: strongStyle),
        const SizedBox(height: 8),
        for (final note in update.notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  ', style: mutedStyle),
                Expanded(child: Text(note, style: mutedStyle)),
              ],
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: GlassButton(label: 'Nanti saja', onTap: () => Navigator.pop(context)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassButton(
                label: 'Update',
                icon: CupertinoIcons.arrow_down_to_line,
                primary: true,
                onTap: () => openLink(context, update.url),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
