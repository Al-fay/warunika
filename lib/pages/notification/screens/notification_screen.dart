import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/core/theme/app_spacing.dart';
import 'package:warunika/core/theme/app_typography.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/app_notification.dart';
import 'package:warunika/pages/history/screens/history_screen.dart';
import 'package:warunika/pages/notification/screens/notify_settings_screen.dart';
import 'package:warunika/pages/product/screens/product_manage_screen.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final _repo = NotificationRepository();
  List<AppNotification> _items = [];
  bool _loading = true;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    _load();
    DataEvents.notifications.addListener(_load);
  }

  @override
  void dispose() {
    DataEvents.notifications.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    try {
      final list = await _repo.getAll();
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _open(AppNotification n) async {
    await _repo.markRead(n.id);
    if (!mounted) return;

    final Widget page = switch (n.type) {
      NotificationType.lowStock ||
      NotificationType.outOfStock => const ProductManageScreen(),
      NotificationType.saleVoid ||
      NotificationType.printFailed => const HistoryScreen(),
    };

    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  int get _unread => _items.where((n) => !n.isRead).length;
  bool get _hasRead => _items.any((n) => n.isRead);

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Notifikasi',
          style: AppTypography.getText(
            size: 17,
            weight: AppTypography.bold,
            color: colors.foreground,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pengaturan notifikasi',
            icon: const Icon(LucideIcons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotifySettingsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Tandai semua dibaca',
            icon: const Icon(LucideIcons.checkCheck),
            onPressed: _unread > 0 ? _repo.markAllRead : null,
          ),
          IconButton(
            tooltip: 'Hapus yang sudah dibaca',
            icon: const Icon(LucideIcons.trash2),
            onPressed: _hasRead ? _repo.clearRead : null,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(
              child: Text(
                'Belum ada notifikasi',
                style: AppTypography.getText(
                  size: 14,
                  color: colors.mutedForeground,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, _) => AppSpacing.sm,
              itemBuilder: (context, index) => _tile(_items[index]),
            ),
    );
  }

  (IconData, Color) _style(NotificationType type) {
    final colors = ShadTheme.of(context).colorScheme;

    return switch (type) {
      NotificationType.lowStock => (
        LucideIcons.triangleAlert,
        Colors.orange.shade700,
      ),
      NotificationType.outOfStock => (LucideIcons.circleX, colors.destructive),
      NotificationType.saleVoid => (LucideIcons.ban, colors.destructive),
      NotificationType.printFailed => (LucideIcons.printer, colors.destructive),
    };
  }

  Widget _tile(AppNotification n) {
    final colors = ShadTheme.of(context).colorScheme;
    final (icon, tone) = _style(n.type);

    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colors.destructive.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(LucideIcons.trash2, color: colors.destructive),
      ),
      onDismissed: (_) {
        // Hapus dari daftar dulu, karena Dismissible menuntut item sudah hilang
        setState(() => _items.removeWhere((e) => e.id == n.id));
        _repo.delete(n.id);
      },
      child: Material(
        color: n.isRead ? colors.card : colors.primary.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: n.isRead
                ? colors.border
                : colors.primary.withValues(alpha: 0.3),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(n),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: tone, size: 20),
                ),
                AppSpacing.mdH,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n.title,
                              style: AppTypography.getText(
                                size: 14,
                                weight: n.isRead
                                    ? AppTypography.medium
                                    : AppTypography.bold,
                                color: colors.foreground,
                              ),
                            ),
                          ),
                          if (!n.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      AppSpacing.xs,
                      Text(
                        n.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.getText(
                          size: 13,
                          color: colors.mutedForeground,
                        ),
                      ),
                      AppSpacing.xs,
                      Text(
                        timeAgo(n.createdAt),
                        style: AppTypography.getText(
                          size: 11,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
