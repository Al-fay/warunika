enum DashboardRange {
  today('Hari ini', 1, 'kemarin'),
  week('7 hari', 7, '7 hari sebelumnya'),
  month('30 hari', 30, '30 hari sebelumnya');

  const DashboardRange(this.label, this.days, this.compareLabel);

  final String label;
  final int days;
  final String compareLabel;

  (DateTime, DateTime) current(DateTime now) {
    final t = DateTime(now.year, now.month, now.day);
    return (
      DateTime(t.year, t.month, t.day - (days - 1)),
      DateTime(t.year, t.month, t.day + 1),
    );
  }

  (DateTime, DateTime) previous(DateTime now) {
    final (from, _) = current(now);
    return (DateTime(from.year, from.month, from.day - days), from);
  }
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

  int get unknownSales => count - knownSales;

  int? get margin => profitNet <= 0 ? null : (profit * 100 / profitNet).round();

  int get average => count == 0 ? 0 : revenue ~/ count;

  int? get revenueChange => prevRevenue == 0
      ? null
      : ((revenue - prevRevenue) * 100 / prevRevenue).round();
}
