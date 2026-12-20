import 'package:material_ui/material_ui.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/pages/notification/screens/notification_screen.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _repo = NotificationRepository();
  int _unread = 0;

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
    try {
      final n = await _repo.unreadCount();
      if (mounted) setState(() => _unread = n);
    } catch (_) {
      // Hanya hiasan, kegagalannya tidak perlu mengganggu
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ShadTheme.of(context).colorScheme;

    return IconButton(
      tooltip: _unread > 0
          ? 'Notifikasi ($_unread belum dibaca)'
          : 'Notifikasi',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NotificationScreen()),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(LucideIcons.bell, size: 22),
          if (_unread > 0)
            Positioned(
              top: -6,
              right: -7,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.destructive,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _unread > 99 ? '99+' : '$_unread',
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
    );
  }
}
