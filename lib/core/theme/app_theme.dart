import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'app_colors.dart';

final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(
  ThemeMode.system,
);

abstract final class AppTheme {
  static final ShadThemeData light = ShadThemeData(
    brightness: Brightness.light,
    colorScheme: const ShadZincColorScheme.light(
      background: AppColors.lightBackground,
      foreground: AppColors.lightForeground,
      card: AppColors.lightCard,
      cardForeground: AppColors.lightForeground,
      border: AppColors.lightBorder,
      muted: AppColors.lightMuted,
      mutedForeground: AppColors.lightMutedForeground,
      primary: AppColors.primary,
      primaryForeground: Colors.white,
      secondary: AppColors.secondary,
      secondaryForeground: Colors.white,
      custom: {'tertiary': AppColors.tertiary, 'neutral': AppColors.neutral},
    ),
  );

  static final ShadThemeData dark = ShadThemeData(
    brightness: Brightness.dark,
    colorScheme: const ShadZincColorScheme.dark(
      background: AppColors.darkBackground,
      foreground: AppColors.darkForeground,
      card: AppColors.darkCard,
      cardForeground: AppColors.darkForeground,
      border: AppColors.darkBorder,
      muted: AppColors.darkMuted,
      mutedForeground: AppColors.darkMutedForeground,
      primary: AppColors.primary,
      primaryForeground: Colors.white,
      secondary: AppColors.secondary,
      secondaryForeground: Colors.white,
      custom: {'tertiary': AppColors.tertiary, 'neutral': AppColors.neutral},
    ),
  );
}
