import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/theme/app_theme.dart';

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

  late final ShadPopoverController _notificationController =
      ShadPopoverController();

  // Dummy notification
  final List<_NotificationItem> _notifications = [
    _NotificationItem(
      title: 'Transaksi Berhasil',
      message: 'Transaksi penjualan berhasil disimpan.',
      time: 'Baru saja',
      icon: Icons.check_circle_outline,
      isRead: false,
    ),
    _NotificationItem(
      title: 'Stok Menipis',
      message: 'Stok produk Kopi Susu hampir habis.',
      time: '5 menit lalu',
      icon: Icons.inventory_2_outlined,
      isRead: false,
    ),
    _NotificationItem(
      title: 'Selamat Datang',
      message: 'Selamat menggunakan aplikasi Warunika.',
      time: '1 jam lalu',
      icon: Icons.waving_hand_outlined,
      isRead: true,
    ),
  ];

  int get _unreadCount => _notifications.where((item) => !item.isRead).length;

  void _markAsRead(int index) {
    setState(() {
      _notifications[index].isRead = true;
    });
  }

  void _markAllAsRead() {
    setState(() {
      for (final item in _notifications) {
        item.isRead = true;
      }
    });
  }

  @override
  void dispose() {
    _themeController.dispose();
    _notificationController.dispose();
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
              width: 35,
              height: 35,
              semanticsLabel: 'Cash Logo',
            ),
            AppSpacing.mdH,
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: AppTypography.getText(
                  size: 24,
                  weight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              Text(
                widget.version,
                style: AppTypography.getText(
                  size: 11,
                  weight: FontWeight.normal,
                  color: colors.mutedForeground,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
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

        // Notification Popover
        if (widget.showNotification) ...[
          ShadPopover(
            controller: _notificationController,
            popover: (context) => SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Notifikasi',
                          style: AppTypography.getText(
                            size: 16,
                            weight: FontWeight.bold,
                            color: colors.foreground,
                          ),
                        ),
                        if (_unreadCount > 0)
                          TextButton(
                            onPressed: _markAllAsRead,
                            child: const Text('Tandai dibaca'),
                          ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  if (_notifications.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(Icons.notifications_none, size: 36),
                          SizedBox(height: 8),
                          Text('Belum ada notifikasi'),
                        ],
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 350),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _notifications[index];

                          return InkWell(
                            onTap: () => _markAsRead(index),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              color: item.isRead
                                  ? Colors.transparent
                                  : colors.primary.withValues(alpha: 0.06),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 22,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            if (!item.isRead)
                                              Container(
                                                width: 7,
                                                height: 7,
                                                decoration: BoxDecoration(
                                                  color: colors.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.message,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.mutedForeground,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          item.time,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: colors.mutedForeground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            child: IconButton(
              onPressed: _notificationController.toggle,
              tooltip: 'Notifikasi',
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_outlined),
                  if (_unreadCount > 0)
                    Positioned(
                      right: -5,
                      top: -5,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _unreadCount > 9 ? '9+' : '$_unreadCount',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          AppSpacing.smH,
        ],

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

class _NotificationItem {
  final String title;
  final String message;
  final String time;
  final IconData icon;
  bool isRead;

  _NotificationItem({
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.isRead,
  });
}
