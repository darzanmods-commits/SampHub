import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/store.dart';
import '../data/updates.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'about_page.dart';
import 'dashboard_page.dart';
import 'home_page.dart';
import 'update_sheet.dart';

/// Kerangka utama dengan tab bar kaca mengambang.
class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.store,
    required this.updates,
    this.initialTab = 0,
  });

  final HubStore store;
  final Updates updates;
  final int initialTab;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _tab = widget.initialTab.clamp(0, 2);

  late final AppLifecycleListener _lifecycle;
  bool _showingUpdate = false;

  @override
  void initState() {
    super.initState();
    // onShow hanya terpanggil setelah aplikasi benar-benar ditinggalkan,
    // bukan saat panel notifikasi ditarik.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        widget.store.refresh();
        _checkForUpdate();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdate());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Pop up muncul setiap aplikasi dibuka selama ada versi baru, juga setelah
  /// pengguna memilih "Nanti saja".
  Future<void> _checkForUpdate() async {
    await widget.updates.check();
    // Jangan menumpuk pop up atau menyela halaman dan dialog yang sedang terbuka.
    if (widget.updates.available == null || _showingUpdate || !mounted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _showingUpdate = true;
    await showUpdateSheet(context, widget.updates);
    _showingUpdate = false;
  }

  void _select(int tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom > 0;
    final isAdmin = widget.store.account != null;
    final items = <(IconData, String)>[
      (CupertinoIcons.square_grid_2x2_fill, 'Beranda'),
      if (isAdmin) (CupertinoIcons.person_crop_circle_fill, 'Admin'),
      (CupertinoIcons.info_circle_fill, 'About'),
    ];
    final pages = <Widget>[
      HomePage(store: widget.store),
      if (isAdmin) DashboardPage(store: widget.store),
      AboutPage(updates: widget.updates),
    ];
    final tab = _tab.clamp(0, items.length - 1);
    return CupertinoPageScaffold(
      child: AppBackground(
        child: Stack(
          children: [
            ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) => IndexedStack(
                index: tab,
                sizing: StackFit.expand,
                children: pages,
              ),
            ),
            if (!keyboard)
              Positioned(
                left: 0,
                right: 0,
                bottom: media.padding.bottom + 12,
                child: Center(
                  child: SizedBox(
                    width: 318,
                    child: _TabBar(
                      items: items,
                      selected: tab,
                      onSelect: _select,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<(IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final last = items.length - 1;
    final alignment = last == 0 ? 0.0 : -1.0 + 2 * selected / last;
    return Glass(
      radius: 34,
      padding: const EdgeInsets.all(5),
      child: SizedBox(
        height: 56,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutBack,
              alignment: Alignment(alignment, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / items.length,
                heightFactor: 1,
                child: const Glass(
                  radius: 28,
                  blur: false,
                  opacity: 1.6,
                  child: SizedBox.expand(),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in items.indexed)
                  Expanded(
                    child: Semantics(
                      selected: index == selected,
                      child: Pressable(
                        onTap: () => onSelect(index),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.$1,
                              size: 22,
                              color: index == selected
                                  ? AppColors.accent
                                  : AppColors.muted,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.$2,
                              textScaler: TextScaler.noScaling,
                              style: captionStyle.copyWith(
                                fontSize: 11,
                                color: index == selected
                                    ? AppColors.accent
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
