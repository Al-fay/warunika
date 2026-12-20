import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/utils/date_format.dart';
import 'package:warunika/models/dashboard_data.dart';

int _intValue(Object? value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value.toString()) ?? 0;
}

class ReportRepository {
  static const lowStockThreshold = 5;

  Future<Database> get _db => AppDatabase.instance.database;

  static const _where =
      "s.status = 'completed' AND s.created_at >= ? AND s.created_at < ?";

  static String _utc(DateTime d) => d.toUtc().toIso8601String();
  static String _two(int n) => n.toString().padLeft(2, '0');

  Future<({int revenue, int count, int items})> _totals(
    Database db,
    DateTime from,
    DateTime to,
  ) async {
    final args = [_utc(from), _utc(to)];

    final sales = await db.rawQuery(
      'SELECT COUNT(*) AS n, COALESCE(SUM(s.total), 0) AS revenue '
      'FROM sales s WHERE $_where',
      args,
    );
    final items = await db.rawQuery(
      'SELECT COALESCE(SUM(i.qty), 0) AS items '
      'FROM sale_items i JOIN sales s ON s.id = i.sale_id WHERE $_where',
      args,
    );

    return (
      revenue: _intValue(sales.first['revenue']),
      count: _intValue(sales.first['n']),
      items: _intValue(items.first['items']),
    );
  }

  Future<DashboardData> load(DashboardRange range, DateTime now) async {
    final db = await _db;
    final (from, to) = range.current(now);
    final (prevFrom, prevTo) = range.previous(now);
    final args = [_utc(from), _utc(to)];

    final cur = await _totals(db, from, to);
    final prev = await _totals(db, prevFrom, prevTo);

    final saleRows = await db.rawQuery(
      'SELECT s.created_at, s.total FROM sales s WHERE $_where',
      args,
    );

    // Dikelompokkan berdasarkan nama yang tersimpan saat dijual, jadi produk
    // yang sudah dihapus tetap muncul di laporan
    final topRows = await db.rawQuery('''
      SELECT i.product_name AS name,
             SUM(i.qty) AS qty,
             SUM(i.qty * i.unit_price) AS revenue
      FROM sale_items i JOIN sales s ON s.id = i.sale_id
      WHERE $_where
      GROUP BY i.product_name
      ORDER BY qty DESC, revenue DESC
      LIMIT 5
      ''', args);

    final payRows = await db.rawQuery('''
      SELECT s.payment_method AS name, COUNT(*) AS n, SUM(s.total) AS total
      FROM sales s WHERE $_where
      GROUP BY s.payment_method
      ORDER BY total DESC
      ''', args);

    final lowRows = await db.rawQuery(
      '''
      SELECT name, stock FROM products
      WHERE is_active = 1 AND stock <= ?
      ORDER BY stock, name COLLATE NOCASE
      LIMIT 8
      ''',
      [lowStockThreshold],
    );
    final lowCount = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM products WHERE is_active = 1 AND stock <= ?',
        [lowStockThreshold],
      ),
    );

    final profitRows = await db.rawQuery('''
  SELECT
    COALESCE(SUM(CASE WHEN c.known = 1 THEN s.subtotal - s.discount END), 0) AS net,
    COALESCE(SUM(CASE WHEN c.known = 1 THEN c.cogs END), 0) AS cogs,
    COALESCE(SUM(CASE WHEN c.known = 1 THEN 1 ELSE 0 END), 0) AS known_n
  FROM sales s
  JOIN (
    SELECT sale_id,
           SUM(unit_cost * qty) AS cogs,
           MIN(CASE WHEN unit_cost IS NULL THEN 0 ELSE 1 END) AS known
    FROM sale_items
    GROUP BY sale_id
  ) c ON c.sale_id = s.id
  WHERE $_where
  ''', args);
    final net = _intValue(profitRows.first['net']);
    final cogs = _intValue(profitRows.first['cogs']);
    final knownSales = _intValue(profitRows.first['known_n']);

    final noCost = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM products WHERE is_active = 1 AND cost IS NULL',
      ),
    );

    return DashboardData(
      revenue: cur.revenue,
      count: cur.count,
      items: cur.items,
      prevRevenue: prev.revenue,
      bars: _bars(range, from, saleRows),
      topProducts: [
        for (final r in topRows)
          TopProduct(
            name: r['name']?.toString() ?? '-',
            qty: _intValue(r['qty']),
            revenue: _intValue(r['revenue']),
          ),
      ],
      payments: [
        for (final r in payRows)
          PaymentShare(
            name: r['name']?.toString() ?? '-',
            count: _intValue(r['n']),
            total: _intValue(r['total']),
          ),
      ],
      lowStock: [
        for (final r in lowRows)
          LowStockItem(
            name: r['name']?.toString() ?? '-',
            stock: _intValue(r['stock']),
          ),
      ],
      lowStockCount: lowCount ?? 0,
      profit: net - cogs,
      profitNet: net,
      knownSales: knownSales,
      productsWithoutCost: noCost ?? 0,
    );
  }

  List<BarPoint> _bars(
    DashboardRange range,
    DateTime from,
    List<Map<String, Object?>> rows,
  ) {
    final hourly = range == DashboardRange.today;
    final totals = List<int>.filled(hourly ? 24 : range.days, 0);
    final start = DateTime.utc(from.year, from.month, from.day);

    for (final r in rows) {
      final t = DateTime.parse(r['created_at'] as String).toLocal();
      final i = hourly
          ? t.hour
          : DateTime.utc(t.year, t.month, t.day).difference(start).inDays;
      if (i >= 0 && i < totals.length) {
        totals[i] += _intValue(r['total']);
      }
    }

    return [
      for (var i = 0; i < totals.length; i++)
        if (hourly)
          BarPoint(
            value: totals[i],
            tooltip: 'Pukul ${_two(i)}.00',
            axis: i % 6 == 0 ? _two(i) : '',
          )
        else
          _dayBar(range, from, i, totals[i]),
    ];
  }

  BarPoint _dayBar(DashboardRange range, DateTime from, int i, int value) {
    final date = DateTime(from.year, from.month, from.day + i);
    return BarPoint(
      value: value,
      tooltip: formatDay(date),
      axis: range == DashboardRange.week
          ? shortDay(date)
          : (i % 5 == 0 ? '${date.day}' : ''),
    );
  }
}
