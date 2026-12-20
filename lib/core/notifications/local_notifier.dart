import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/settings_repository.dart';
import 'package:warunika/models/app_notification.dart';
import 'package:warunika/core/theme/app_colors.dart';

class LocalNotifier {
  LocalNotifier._();
  static final LocalNotifier instance = LocalNotifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _settingsRepo = SettingsRepository();

  bool _ready = false;
  bool _running = false;
  bool _again = false;
  String _lastShown = ''; // created_at terbaru yang sudah ditangani

  static const _reminderId = 1;

  static const _alerts = AndroidNotificationDetails(
    'warunika_alerts',
    'Peringatan toko',
    channelDescription:
        'Stok menipis, transaksi dibatalkan, dan struk gagal dicetak',
    importance: Importance.high,
    priority: Priority.high,
    color: AppColors.primary,
  );

  static const _reminders = AndroidNotificationDetails(
    'warunika_reminder',
    'Pengingat harian',
    channelDescription: 'Pengingat tutup kasir',
    color: AppColors.primary,
  );

  static const _iosDetails = DarwinNotificationDetails(
    presentAlert: true,
    presentBanner: true,
    presentList: true,
    presentSound: true,
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> init() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;

    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          // android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('NOTIF init gagal: $e');
      return; // aplikasi tetap jalan tanpa notifikasi sistem
    }

    // Notifikasi yang sudah ada tidak dimunculkan ulang
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery(
      "SELECT COALESCE(MAX(created_at), '') AS t FROM notifications",
    );
    _lastShown = rows.first['t'] as String;

    DataEvents.notifications.addListener(_onChanged);
    DataEvents.settings.addListener(_applyReminder);
    await _applyReminder();
  }

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      if (Platform.isIOS) {
        return await _ios?.requestPermissions(alert: true, sound: true) ??
            false;
      }
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _allowed() async {
    try {
      if (Platform.isIOS) {
        return (await _ios?.checkPermissions())?.isEnabled ?? false;
      }
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onChanged() async {
    if (!_ready) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _flush();
      } while (_again);
    } finally {
      _running = false;
    }
  }

  Future<void> _flush() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'notifications',
      where: 'created_at > ? AND read_at IS NULL',
      whereArgs: [_lastShown],
      orderBy: 'created_at',
    );
    if (rows.isEmpty) return;

    // Dicatat sebelum menampilkan, supaya tidak muncul dua kali
    _lastShown = rows.last['created_at'] as String;

    final prefs = await _settingsRepo.getNotifySettings();
    if (!prefs.system || !await _allowed()) return;

    for (final row in rows) {
      final n = AppNotification.fromMap(row);
      await _plugin.show(
        id: n.id.hashCode & 0x7fffffff,
        title: n.title,
        body: n.body,
        notificationDetails: const NotificationDetails(
          android: _alerts,
          iOS: _iosDetails,
        ),
      );
    }
  }

  Future<void> _applyReminder() async {
    if (!_ready) return;

    try {
      await _plugin.cancel(id: _reminderId);

      final prefs = await _settingsRepo.getNotifySettings();
      if (!prefs.reminder) return;

      final now = DateTime.now();
      var at = DateTime(
        now.year,
        now.month,
        now.day,
        prefs.reminderHour,
        prefs.reminderMinute,
      );
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));

      // Waktu dijadwalkan sebagai saat yang tepat (UTC) dan diulang setiap hari
      // pada jam yang sama. Aman untuk zona waktu tanpa jam musim panas,
      // seperti WIB, WITA, dan WIT
      await _plugin.zonedSchedule(
        id: _reminderId,
        title: 'Waktunya tutup kasir',
        body: 'Cek ringkasan penjualan hari ini di Dashboard',
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: _reminders,
          iOS: _iosDetails,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('NOTIF pengingat gagal: $e');
    }
  }

  Future<void> showTest() async {
    if (!_ready || !await _allowed()) return;
    await _plugin.show(
      id: 2,
      title: 'Tes notifikasi',
      body: 'Kalau ini muncul di bilah status, pengaturannya sudah benar',
      notificationDetails: const NotificationDetails(
        android: _alerts,
        iOS: _iosDetails,
      ),
    );
  }
}
