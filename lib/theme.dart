import 'package:cupertino_ui/cupertino_ui.dart';

abstract final class AppColors {
  static const background = Color(0xFF05070D);
  static const accent = Color(0xFF1E84FF);
  static const text = Color(0xFFF4F6FB);
  static const muted = Color(0xFF9AA6BF);
  static const faint = Color(0xFF64708A);
  static const danger = Color(0xFFFF5A5F);
}

const appTheme = CupertinoThemeData(
  brightness: Brightness.dark,
  primaryColor: AppColors.accent,
  scaffoldBackgroundColor: AppColors.background,
  textTheme: CupertinoTextThemeData(
    textStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      height: 1.35,
      letterSpacing: -0.2,
      color: AppColors.text,
    ),
  ),
);

const titleStyle = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.9,
  height: 1.15,
);
const headingStyle = TextStyle(
  fontSize: 21,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.5,
);
const strongStyle = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.3,
);
const mutedStyle = TextStyle(fontSize: 14, color: AppColors.muted);
const captionStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: AppColors.faint,
  letterSpacing: 0,
);
