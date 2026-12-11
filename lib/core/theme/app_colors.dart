import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

abstract final class AppColors {
  // Brand colors
  static const Color primary = Color(0xFFE11D48);
  static const Color secondary = Color(0xFF905694);
  static const Color tertiary = Color(0xFF16A34A);
  static const Color neutral = Color(0xFF09090B);

  // Semantic colors
  static const Color success = tertiary;
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF2563EB);

  // Light surfaces
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightForeground = Color(0xFF09090B);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE4E4E7);
  static const Color lightMuted = Color(0xFFF4F4F5);
  static const Color lightMutedForeground = Color(0xFF71717A);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF09090B);
  static const Color darkForeground = Color(0xFFFAFAFA);
  static const Color darkCard = Color(0xFF18181B);
  static const Color darkBorder = Color(0xFF27272A);
  static const Color darkMuted = Color(0xFF27272A);
  static const Color darkMutedForeground = Color(0xFFA1A1AA);
}

extension AppShadColors on ShadColorScheme {
  Color get tertiary => custom['tertiary']!;

  Color get neutral => custom['neutral']!;
}
