import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/theme/app_theme.dart';
import 'package:warunika/pages/notification/widgets/notification_bell.dart';

class GlobalAppBar extends StatefulWidget implements PreferredSizeWidget {
  const GlobalAppBar({
    super.key,
    this.title = 'Warunika',
    this.version = 'v1.0.0',
    this.showLogo = true,
    this.showTheme = true,
    this.showNotification = true,
    this.showProfile = true,
    this.onProfilePressed,
  });

  final String title;
  final String version;

  final bool showLogo;
  final bool showTheme;
  final bool showNotification;
  final bool showProfile;

  final VoidCallback? onProfilePressed;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<GlobalAppBar> createState() => _GlobalAppBarState();
}

class _GlobalAppBarState extends State<GlobalAppBar> {
  late final ShadPopoverController _themeController = ShadPopoverController();

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return AppBar(
      title: Row(
        children: [
          if (widget.showLogo) ...[
            SvgPicture.asset(
              'assets/cash.svg',
              width: 30,
              height: 30,
              semanticsLabel: 'Cash Logo',
            ),
            AppSpacing.smH,
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.getText(
                    size: 20,
                    weight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                Text(
                  widget.version,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.getText(
                    size: 10,
                    weight: FontWeight.normal,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Theme
        if (widget.showTheme) ...[
          ShadPopover(
            controller: _themeController,
            popover: (context) => SizedBox(
              width: 160,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(
                      Icons.settings_brightness_outlined,
                      size: 16,
                    ),
                    onPressed: () {
                      appThemeMode.value = ThemeMode.system;
                      _themeController.hide();
                    },
                    child: const Text('System'),
                  ),
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(Icons.light_mode_outlined, size: 16),
                    onPressed: () {
                      appThemeMode.value = ThemeMode.light;
                      _themeController.hide();
                    },
                    child: const Text('Light'),
                  ),
                  ShadButton.ghost(
                    mainAxisAlignment: MainAxisAlignment.start,
                    leading: const Icon(Icons.dark_mode_outlined, size: 16),
                    onPressed: () {
                      appThemeMode.value = ThemeMode.dark;
                      _themeController.hide();
                    },
                    child: const Text('Dark'),
                  ),
                ],
              ),
            ),
            child: IconButton(
              onPressed: _themeController.toggle,
              tooltip: 'Ubah Tema',
              icon: Icon(
                isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
              ),
            ),
          ),
          AppSpacing.smH,
        ],

        // Notification
        if (widget.showNotification) ...[
          const NotificationBell(),
          AppSpacing.smH,
        ],

        // Profile
        if (widget.showProfile) ...[
          IconButton(
            onPressed: widget.onProfilePressed,
            tooltip: 'Profil',
            icon: const Icon(Icons.account_circle),
          ),
          AppSpacing.smH,
        ],
      ],
    );
  }
}
