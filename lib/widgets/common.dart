import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../data/script.dart';
import '../theme.dart';
import 'glass.dart';

/// Latar dengan cahaya biru lembut agar kaca punya sesuatu untuk dibiaskan.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: _GlowPainter())),
          child,
        ],
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    void glow(double x, double y, double r, Color color) {
      final center = Offset(size.width * x, size.height * y);
      final radius = size.width * r;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(0.95, 0.02, 0.95, const Color(0x660A5CFF));
    glow(0.0, 0.42, 0.80, const Color(0x38123C9E));
    glow(0.85, 0.92, 0.90, const Color(0x401E84FF));
  }

  @override
  bool shouldRepaint(_GlowPainter old) => false;
}

/// Logo aplikasi pada ukuran yang diminta.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      width: size,
      height: size,
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      filterQuality: FilterQuality.medium,
      semanticLabel: 'SampHub',
    );
  }
}

/// Foto preview script dari Storage.
class ScriptPreview extends StatelessWidget {
  const ScriptPreview(this.url, {super.key});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: 1080,
          semanticLabel: 'Foto preview',
          errorBuilder: (context, error, stack) => const ColoredBox(
            color: Color(0x14FFFFFF),
            child: Icon(CupertinoIcons.photo, color: AppColors.faint),
          ),
        ),
      ),
    );
  }
}

class CategoryTag extends StatelessWidget {
  const CategoryTag(this.category, {super.key});

  final ScriptCategory category;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: category.color.withValues(alpha: 0.16),
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          category.label,
          style: captionStyle.copyWith(color: category.color),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.action,
    this.onAction,
  });

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Column(
        children: [
          const Opacity(opacity: 0.85, child: Logo(size: 76)),
          const SizedBox(height: 16),
          Text(message, style: mutedStyle, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: GlassButton(label: action!, onTap: onAction),
            ),
          ],
        ],
      ),
    );
  }
}

void showToast(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) =>
        _Toast(message: message, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 24,
      right: 24,
      child: IgnorePointer(
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: Glass(
              opacity: 2,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                widget.message,
                textAlign: TextAlign.center,
                style: appTheme.textTheme.textStyle.copyWith(fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String action,
}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(title),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Sheet kaca dari bawah.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    barrierColor: const Color(0x99000000),
    builder: (context) {
      final media = MediaQuery.of(context);
      final bottom = media.viewInsets.bottom > 0
          ? media.viewInsets.bottom
          : media.padding.bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(8, media.padding.top + 24, 8, 8 + bottom),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: DefaultTextStyle(
            style: appTheme.textTheme.textStyle,
            child: Glass(
              radius: 36,
              opacity: 2.4,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 5,
                        decoration: const ShapeDecoration(
                          color: Color(0x50FFFFFF),
                          shape: StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Builder(builder: builder),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Area gulir halaman utama dengan bar kaca yang muncul saat konten naik ke
/// bawah status bar (gaya scroll edge iOS).
class PageScroll extends StatefulWidget {
  const PageScroll({super.key, required this.slivers, this.onRefresh});

  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;

  @override
  State<PageScroll> createState() => _PageScrollState();
}

class _PageScrollState extends State<PageScroll> {
  bool _scrolled = false;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned.fill(
          top: padding.top,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              final scrolled = n.metrics.pixels > 4;
              if (n.depth == 0 && scrolled != _scrolled) {
                setState(() => _scrolled = scrolled);
              }
              return false;
            },
            child: CustomScrollView(
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                if (widget.onRefresh != null)
                  CupertinoSliverRefreshControl(onRefresh: widget.onRefresh),
                ...widget.slivers,
                SliverPadding(
                  padding: EdgeInsets.only(bottom: padding.bottom + 110),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: padding.top,
          child: AnimatedOpacity(
            opacity: _scrolled ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Glass(
              radius: 0,
              opacity: 1.5,
              child: SizedBox.expand(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Membatasi lebar konten agar tetap rapi di tablet.
class SliverContent extends StatelessWidget {
  const SliverContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: child,
          ),
        ),
      ),
    );
  }
}
