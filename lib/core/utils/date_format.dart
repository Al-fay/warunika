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
