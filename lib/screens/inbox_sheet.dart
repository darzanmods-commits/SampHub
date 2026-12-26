import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/community.dart';
import '../data/script.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Ikon kotak surat dengan titik penanda pengumuman yang belum dibaca.
class InboxButton extends StatelessWidget {
  const InboxButton(this.store, {super.key});

  final HubStore store;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GlassIconButton(
          icon: CupertinoIcons.tray,
          label: 'Inbox',
          onTap: () => _open(context),
        ),
        if (store.hasUnread)
          const Positioned(
            right: 8,
            top: 8,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(dimension: 9),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _open(BuildContext context) async {
    store.refreshAnnouncements();
    await showGlassSheet<void>(context, builder: (_) => _Inbox(store));
    await store.markInboxSeen();
  }
}

class _Inbox extends StatelessWidget {
  const _Inbox(this.store);

  final HubStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Inbox', style: headingStyle),
          const SizedBox(height: 14),
          if (store.announcements.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'Belum ada pengumuman',
                style: mutedStyle,
                textAlign: TextAlign.center,
              ),
            ),
          for (final item in store.announcements)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnnouncementCard(item),
            ),
        ],
      ),
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard(this.item, {super.key, this.trailing});

  final Announcement item;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Glass(
      blur: false,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: strongStyle),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.description, style: mutedStyle),
                ],
                const SizedBox(height: 10),
                Text(
                  '${item.author} · ${formatDate(item.createdAt)} · sampai ${formatDateTime(item.expiresAt)}',
                  style: captionStyle,
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
