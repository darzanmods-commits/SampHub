import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/community.dart';
import '../data/repository.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'inbox_sheet.dart';

/// Kelola pengumuman, untuk admin dan developer.
class AnnouncementsSection extends StatelessWidget {
  const AnnouncementsSection({super.key, required this.store});

  final HubStore store;

  Future<void> _delete(BuildContext context, Announcement item) async {
    if (!await confirm(
      context,
      title: 'Hapus "${item.title}"?',
      action: 'Hapus',
    )) {
      return;
    }
    try {
      await store.repository.deleteAnnouncement(item.id);
      if (context.mounted) showToast(context, 'Pengumuman dihapus');
    } on HubException catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
    await store.refreshAnnouncements();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassButton(
          label: 'Buat pengumuman',
          icon: CupertinoIcons.add,
          primary: true,
          onTap: () => showGlassSheet<void>(
            context,
            builder: (_) => _NewAnnouncementForm(store),
          ),
        ),
        const SizedBox(height: 18),
        if (store.announcements.isEmpty)
          const EmptyState(message: 'Belum ada pengumuman aktif'),
        for (final item in store.announcements)
          Padding(
            key: ValueKey(item.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: AnnouncementCard(
              item,
              trailing: CupertinoButton(
                padding: const EdgeInsets.all(6),
                minimumSize: Size.zero,
                onPressed: () => _delete(context, item),
                child: const Icon(
                  CupertinoIcons.trash,
                  size: 20,
                  color: AppColors.danger,
                  semanticLabel: 'Hapus',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

enum _Unit {
  hours('Jam', 1),
  days('Hari', 24);

  const _Unit(this.label, this.inHours);

  final String label;
  final int inHours;
}

class _NewAnnouncementForm extends StatefulWidget {
  const _NewAnnouncementForm(this.store);

  final HubStore store;

  @override
  State<_NewAnnouncementForm> createState() => _NewAnnouncementFormState();
}

class _NewAnnouncementFormState extends State<_NewAnnouncementForm> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _duration = TextEditingController(text: '3');
  _Unit _unit = _Unit.days;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      return showToast(context, 'Judul wajib diisi');
    }
    final hours = (int.tryParse(_duration.text.trim()) ?? 0) * _unit.inHours;
    if (hours < 1 || hours > 8760) {
      return showToast(context, 'Durasi 1 jam sampai 365 hari');
    }

    setState(() => _busy = true);
    try {
      await widget.store.repository.postAnnouncement(
        title,
        _description.text.trim(),
        hours,
      );
      await widget.store.refreshAnnouncements();
      if (!mounted) return;
      showToast(context, 'Pengumuman dikirim');
      Navigator.pop(context);
    } on HubException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Pengumuman baru', style: headingStyle),
        const SizedBox(height: 16),
        GlassField(controller: _title, placeholder: 'Judul', maxLength: 120),
        const SizedBox(height: 10),
        GlassField(
          controller: _description,
          placeholder: 'Deskripsi',
          lines: 4,
          maxLength: 4000,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: 14),
        const Text('Tampil selama', style: mutedStyle),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
              width: 100,
              child: GlassField(
                controller: _duration,
                placeholder: 'Durasi',
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlassSegments<_Unit>(
                values: _Unit.values,
                selected: _unit,
                labelOf: (u) => u.label,
                onChanged: (u) => setState(() => _unit = u),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        GlassButton(label: 'Kirim', primary: true, busy: _busy, onTap: _save),
      ],
    );
  }
}
