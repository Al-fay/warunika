import 'package:warunika/core/utils/date_format.dart';

enum DashboardRange {
  today('Hari ini', 1),
  week('7 hari', 7),
  month('30 hari', 30);

  const DashboardRange(this.label, this.days);

  final String label;
  final int days;
}

class ReportPeriod {
  const ReportPeriod._({
    required this.from,
    required this.to,
    required this.label,
    required this.title,
    required this.compareLabel,
  });

  final DateTime from;
  final DateTime to;
  final String label;
  final String title;
  final String compareLabel;

  factory ReportPeriod.present(DashboardRange range, DateTime now) {
    final today = startOfDay(now);

    return ReportPeriod._(
      from: DateTime(today.year, today.month, today.day - (range.days - 1)),
      to: DateTime(today.year, today.month, today.day + 1),
      label: range.label,
      title: range.label.trim(),
      compareLabel: switch (range) {
        DashboardRange.today => 'kemarin',
        DashboardRange.week => '7 hari sebelumnya',
        DashboardRange.month => '30 hari sebelumnya',
      },
    );
  }

  factory ReportPeriod.custom(DateTime start, DateTime end) {
    final from = startOfDay(start);
    final last = startOfDay(end);
    final text = formatRange(from, last);
    final days =
        DateTime.utc(
          last.year,
          last.month,
          last.day,
        ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
        1;

    return ReportPeriod._(
      from: from,
      to: DateTime(last.year, last.month, last.day + 1),
      label: text,
      title: text,
      compareLabel: days == 1 ? 'hari sebelumnya' : '$days hari sebelumnya',
    );
  }

  int get days => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  bool get hourly => days == 1;

  int get bucketDays => days <= 31 ? 1 : (days <= 92 ? 7 : 30);
  int get bucketCount => (days + bucketDays - 1) ~/ bucketDays;

  String get unit => hourly
      ? 'per jam'
      : switch (bucketDays) {
          1 => 'per hari',
          7 => 'per minggu',
          _ => 'per 30 hari',
        };

  (DateTime, DateTime) get previous =>
      (DateTime(from.year, from.month, from.day - days), from);
}

class BarPoint {
  const BarPoint({required this.value, required this.tooltip, this.axis = ''});

  final int value;
  final String tooltip;
  final String axis;
}

class TopProduct {
  const TopProduct({
    required this.name,
    required this.qty,
    required this.revenue,
  });

  final String name;
  final int qty;
  final int revenue;
}

class PaymentShare {
  const PaymentShare({
    required this.name,
    required this.count,
    required this.total,
  });

  final String name;
  final int count;
  final int total;
}

class LowStockItem {
  const LowStockItem({required this.name, required this.stock});

  final String name;
  final int stock;
}

class DashboardData {
  const DashboardData({
    required this.revenue,
    required this.count,
    required this.items,
    required this.prevRevenue,
    required this.bars,
    required this.topProducts,
    required this.payments,
    required this.lowStock,
    required this.lowStockCount,
    required this.profit,
    required this.profitNet,
    required this.knownSales,
    required this.productsWithoutCost,
    required this.period,
  });

  final int revenue;
  final int count;
  final int items;
  final int prevRevenue;
  final List<BarPoint> bars;
  final List<TopProduct> topProducts;
  final List<PaymentShare> payments;
  final List<LowStockItem> lowStock;
  final int lowStockCount;
  final int profit;
  final int profitNet;
  final int knownSales;
  final int productsWithoutCost;
  final ReportPeriod period;

  int get unknownSales => count - knownSales;

  int? get margin => profitNet <= 0 ? null : (profit * 100 / profitNet).round();

  int get average => count == 0 ? 0 : revenue ~/ count;

  int? get revenueChange => prevRevenue == 0
      ? null
      : ((revenue - prevRevenue) * 100 / prevRevenue).round();
}
