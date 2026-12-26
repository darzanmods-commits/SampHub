import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme.dart';

/// Permukaan Liquid Glass: blur + saturasi, tint, tepi gelap tipis,
/// dan pantulan specular di sisi atas-kiri serta bawah-kanan.
///
/// [blur] dipakai untuk lapisan mengambang (bar, sheet, field). Kartu di dalam
/// daftar memakai `blur: false` agar gulir tetap ringan.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.tint,
    this.blur = true,
    this.opacity = 1,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final bool blur;

  /// Di atas 1 membuat kaca lebih pekat (dipakai sheet dan dialog).
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final borderRadius = BorderRadius.circular(radius);
    final base = tint ?? const Color(0xFF8FA6D8);
    final strength = tint == null ? opacity : 4.5 * opacity;

    Widget surface = CustomPaint(
      foregroundPainter: _RimPainter(radius),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              base.withValues(alpha: (0.16 * strength).clamp(0, 0.95)),
              base.withValues(alpha: (0.07 * strength).clamp(0, 0.85)),
            ],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );

    if (highContrast) {
      surface = DecoratedBox(
        decoration: ShapeDecoration(
          color: const Color(0xFF131A2B),
          shape: RoundedSuperellipseBorder(borderRadius: borderRadius),
        ),
        child: surface,
      );
    } else if (blur) {
      surface = BackdropFilter(
        filter: ImageFilter.compose(
          outer: const ColorFilter.matrix(_saturate),
          inner: ImageFilter.blur(
            sigmaX: 22,
            sigmaY: 22,
            tileMode: TileMode.mirror,
          ),
        ),
        child: surface,
      );
    }

    return ClipRSuperellipse(borderRadius: borderRadius, child: surface);
  }

  // Saturasi 1.6
  static const _saturate = <double>[
    1.4722, -0.4291, -0.0433, 0, 0, //
    -0.1278, 1.1709, -0.0433, 0, 0, //
    -0.1278, -0.4291, 1.5567, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius == 0) return;
    final rect = Offset.zero & size;
    final r = Radius.circular(radius.clamp(0, size.shortestSide / 2));
    canvas.drawRSuperellipse(
      RSuperellipse.fromRectAndRadius(rect.deflate(0.4), r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x40000000),
    );
    canvas.drawRSuperellipse(
      RSuperellipse.fromRectAndRadius(rect.deflate(1.2), r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x80FFFFFF),
            Color(0x14FFFFFF),
            Color(0x0AFFFFFF),
            Color(0x45FFFFFF),
          ],
          stops: [0, 0.35, 0.65, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}

/// Sentuhan yang mengecil halus saat ditekan.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) => setState(() => _down = value);

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool primary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: busy ? null : onTap,
      child: Glass(
        radius: 27,
        tint: primary ? AppColors.accent : null,
        child: SizedBox(
          height: 54,
          child: Center(
            child: busy
                ? const CupertinoActivityIndicator()
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    // Mengecil jika tombol sempit atau teks sistem diperbesar.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 20, color: AppColors.text),
                            const SizedBox(width: 8),
                          ],
                          Text(label, style: strongStyle),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      child: Glass(
        radius: 22,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icon, size: 20, color: AppColors.text),
        ),
      ),
    );
  }
}

class GlassField extends StatelessWidget {
  const GlassField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.icon,
    this.obscure = false,
    this.lines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String placeholder;
  final IconData? icon;
  final bool obscure;
  final int lines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: lines > 1 ? 22 : 26,
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        obscureText: obscure,
        minLines: lines,
        maxLines: lines > 1 ? lines + 4 : 1,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autofillHints: autofillHints,
        autocorrect: false,
        enableSuggestions: !obscure,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: const BoxDecoration(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        placeholderStyle: const TextStyle(color: AppColors.faint),
        prefix: icon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 18),
                child: Icon(icon, size: 19, color: AppColors.muted),
              ),
        suffix: suffix,
      ),
    );
  }
}

/// Segmented control dengan pil kaca yang bergeser.
class GlassSegments<T> extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final index = values.indexOf(selected);
    return Glass(
      radius: 22,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: 36,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              alignment: Alignment(
                values.length == 1 ? 0 : -1 + 2 * index / (values.length - 1),
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / values.length,
                heightFactor: 1,
                child: const Glass(
                  radius: 18,
                  blur: false,
                  opacity: 1.8,
                  child: SizedBox.expand(),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final value in values)
                  Expanded(
                    child: Semantics(
                      selected: value == selected,
                      child: Pressable(
                        onTap: () => onChanged(value),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                labelOf(value),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: value == selected
                                      ? AppColors.text
                                      : AppColors.muted,
                                ),
                              ),
                            ),
                          ),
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
