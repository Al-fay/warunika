const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _two(int n) => n.toString().padLeft(2, '0');

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// "14:05"
String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// "Jumat, 18 Des 2026"
String formatDay(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// "18 Des 2026, 14:05"
String formatDateTime(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}, ${formatTime(d)}';

String shortDay(DateTime d) => _days[d.weekday - 1].substring(0, 3);

/// "Baru saja", "5 menit lalu", "3 jam lalu", "2 hari lalu"
String timeAgo(DateTime t, [DateTime? now]) {
  final diff = (now ?? DateTime.now()).difference(t);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return formatDateTime(t);
}

/// "18 Des 2026" atau "12 Des – 18 Des 2026"
String formatRange(DateTime a, DateTime b) {
  final sameDay = a.year == b.year && a.month == b.month && a.day == b.day;
  if (sameDay) return '${a.day} ${_months[a.month - 1]} ${a.year}';

  if (a.year == b.year) {
    return '${a.day} ${_months[a.month - 1]} – '
        '${b.day} ${_months[b.month - 1]} ${b.year}';
  }
  return '${a.day} ${_months[a.month - 1]} ${a.year} – '
      '${b.day} ${_months[b.month - 1]} ${b.year}';
}
