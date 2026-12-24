import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/dashboard_data.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/store_profile.dart';

enum ReportFormat { pdf, xlsx }

/// Semua yang dibutuhkan pembuat file. Isinya data biasa saja, jadi bisa
/// dikirim ke isolate (proses terpisah) tanpa membuat layar membeku
class ReportExportData {
  const ReportExportData({
    required this.store,
    required this.dashboard,
    required this.sales,
    required this.generatedAt,
    required this.accent,
  });

  final StoreProfile store;
  final DashboardData dashboard;
  final List<Sale> sales; // terbaru dulu
  final DateTime generatedAt;
  final int accent; // warna utama, format ARGB

  ReportPeriod get period => dashboard.period;

  // "12 Des - 18 Des 2026"
  String get periodText => formatRange(
    period.from,
    DateTime(period.to.year, period.to.month, period.to.day - 1),
  );
}