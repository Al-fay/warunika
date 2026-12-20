class NotifySettings {
  const NotifySettings({
    this.system = false,
    this.reminder = false,
    this.reminderHour = 21,
    this.reminderMinute = 0,
  });

  final bool system; // cermin ke bilah status
  final bool reminder; // pengingat tutup kasir
  final int reminderHour;
  final int reminderMinute;

  static const _kSystem = 'notify.system';
  static const _kReminder = 'notify.reminder';
  static const _kTime = 'notify.reminder_time';

  String get timeLabel =>
      '${reminderHour.toString().padLeft(2, '0')}.'
      '${reminderMinute.toString().padLeft(2, '0')}';

  NotifySettings copyWith({
    bool? system,
    bool? reminder,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return NotifySettings(
      system: system ?? this.system,
      reminder: reminder ?? this.reminder,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  factory NotifySettings.fromMap(Map<String, String> map) {
    const d = NotifySettings();
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(map[_kTime] ?? '');
    final h = int.tryParse(m?.group(1) ?? '');
    final min = int.tryParse(m?.group(2) ?? '');
    final validTime = h != null && min != null && h < 24 && min < 60;

    return NotifySettings(
      system: map[_kSystem] == '1',
      reminder: map[_kReminder] == '1',
      reminderHour: validTime ? h : d.reminderHour,
      reminderMinute: validTime ? min : d.reminderMinute,
    );
  }

  Map<String, String> toMap() => {
    _kSystem: system ? '1' : '0',
    _kReminder: reminder ? '1' : '0',
    _kTime: '$reminderHour:${reminderMinute.toString().padLeft(2, '0')}',
  };
}
