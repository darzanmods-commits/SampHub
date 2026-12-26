import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/repository.dart';
import '../data/script.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'admins_section.dart';
import 'announcements_section.dart';
import 'devices_section.dart';
import 'editor_page.dart';

enum _Section {
  scripts('Script'),
  announcements('Pengumuman'),
  admins('Admin'),
  devices('Perangkat');

  const _Section(this.label);

  final String label;
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.store});

  final HubStore store;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  _Section _section = _Section.scripts;
  final _admins = GlobalKey<AdminsSectionState>();
  final _devices = GlobalKey<DevicesSectionState>();

  HubStore get store => widget.store;

  Future<void> _refresh() async {
    await store.refresh();
    await _admins.currentState?.load();
    await _devices.currentState?.load();
  }

  void _edit(BuildContext context, [Script? script]) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => EditorPage(store: store, script: script),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Script script) async {
    if (!await confirm(
      context,
      title: 'Hapus "${script.title}"?',
      action: 'Hapus',
    )) {
      return;
    }
    try {
      await store.delete(script.id);
      if (context.mounted) showToast(context, 'Script dihapus');
    } on HubException catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    if (!await confirm(context, title: 'Keluar dari akun?', action: 'Keluar')) {
      return;
    }
    try {
      await store.signOut();
    } on HubException catch (e) {
      if (context.mounted) showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scripts = store.scripts;
    final account = store.account;
    if (account == null) return const SizedBox.shrink();
    final sections = account.isDeveloper
        ? _Section.values
        : [_Section.scripts, _Section.announcements];
    final section = sections.contains(_section) ? _section : _Section.scripts;
    return PageScroll(
      onRefresh: _refresh,
      slivers: [
        SliverContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Row(
                children: [
                  const Logo(size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Dashboard', style: headingStyle),
                        Text(
                          '${account.username} · ${account.role.label}',
                          style: captionStyle,
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: CupertinoIcons.square_arrow_right,
                    label: 'Keluar',
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GlassSegments<_Section>(
                values: sections,
                selected: section,
                labelOf: (s) => s.label,
                onChanged: (s) => setState(() => _section = s),
              ),
              if (section == _Section.announcements) ...[
                const SizedBox(height: 14),
                AnnouncementsSection(store: store),
              ] else if (section == _Section.admins) ...[
                const SizedBox(height: 14),
                AdminsSection(key: _admins, repository: store.repository),
              ] else if (section == _Section.devices) ...[
                const SizedBox(height: 14),
                DevicesSection(key: _devices, repository: store.repository),
              ] else ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    _Stat('Total', scripts.length, AppColors.text),
                    for (final c in ScriptCategory.values) ...[
                      const SizedBox(width: 8),
                      _Stat(
                        c.label,
                        scripts.where((s) => s.category == c).length,
                        c.color,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                GlassButton(
                  label: 'Tambah script',
                  icon: CupertinoIcons.add,
                  primary: true,
                  onTap: () => _edit(context),
                ),
                const SizedBox(height: 18),
                if (store.error != null) ...[
                  Text(
                    store.error!,
                    style: mutedStyle.copyWith(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                ],
                if (scripts.isEmpty && !store.loading && store.error == null)
                  const EmptyState(message: 'Belum ada script'),
                for (final script in scripts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Glass(
                      blur: false,
                      radius: 22,
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  script.title,
                                  style: strongStyle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                CategoryTag(script.category),
                              ],
                            ),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.all(10),
                            onPressed: () => _edit(context, script),
                            child: const Icon(
                              CupertinoIcons.pencil,
                              size: 20,
                              semanticLabel: 'Ubah',
                            ),
                          ),
                          CupertinoButton(
                            padding: const EdgeInsets.all(10),
                            onPressed: () => _delete(context, script),
                            child: const Icon(
                              CupertinoIcons.trash,
                              size: 20,
                              color: AppColors.danger,
                              semanticLabel: 'Hapus',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Glass(
        blur: false,
        radius: 20,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          children: [
            Text('$value', style: headingStyle.copyWith(color: color)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: captionStyle),
            ),
          ],
        ),
      ),
    );
  }
}
