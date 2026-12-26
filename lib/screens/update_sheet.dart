import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/updates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Pop up versi baru beserta daftar perubahannya.
Future<void> showUpdateSheet(BuildContext context, Updates updates) {
  final update = updates.available!;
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
        ListenableBuilder(
          listenable: updates,
          builder: (context, _) {
            final progress = updates.progress;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (progress != null) ...[
                  _ProgressBar(progress),
                  const SizedBox(height: 12),
                ] else if (updates.problem != null) ...[
                  Text(
                    updates.problem!,
                    style: mutedStyle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                ],
                GlassButton(
                  label: updates.downloaded ? 'Pasang' : 'Update',
                  icon: CupertinoIcons.arrow_down_to_line,
                  primary: true,
                  busy: progress != null,
                  onTap: updates.downloadAndInstall,
                ),
                const SizedBox(height: 10),
                GlassButton(
                  label: 'Nanti',
                  onTap: () => Navigator.pop(context),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: ColoredBox(
              color: const Color(0x33FFFFFF),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value,
                child: const ColoredBox(color: AppColors.accent),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Mengunduh ${(value * 100).round()}%',
          style: captionStyle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
