import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/utils/id.dart';

abstract final class DemoData {
  static Future<int> seed() async {
    if (!kDebugMode) return 0; // tidak aktif di versi rilis

    final db = await AppDatabase.instance.database;
    final products = await db.query(
      'products',
      columns: ['id', 'name', 'price'],
      where: 'is_active = 1',
      limit: 20,
    );
    if (products.isEmpty) return 0;

    final rnd = Random(42);
    final now = DateTime.now();
    const methods = ['Tunai', 'QRIS', 'Transfer Bank'];
    var made = 0;

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (var d = 0; d < 120; d++) {
        for (var k = 0, n = 2 + rnd.nextInt(6); k < n; k++) {
          final at = DateTime(
            now.year,
            now.month,
            now.day - d,
            8 + rnd.nextInt(14),
            rnd.nextInt(60),
          );
          if (at.isAfter(now)) continue;

          final saleId = 'demo-${generateId()}';
          final lines = <Map<String, Object?>>[];
          var subtotal = 0;

          // Item dikumpulkan dulu, belum ditulis
          for (var j = 0, m = 1 + rnd.nextInt(3); j < m; j++) {
            final p = products[rnd.nextInt(products.length)];
            final qty = 1 + rnd.nextInt(3);
            final price = p['price'] as int;
            subtotal += price * qty;

            lines.add({
              'id': generateId(),
              'sale_id': saleId,
              'product_id': p['id'],
              'product_name': p['name'],
              'unit_price': price,
              'unit_cost': price * 6 ~/ 10,
              'qty': qty,
              'options_json': jsonEncode(<String>[]),
            });
          }

          final tax = (subtotal * 10 + 50) ~/ 100;
          final total = subtotal + tax;

          // Induk dulu...
          batch.insert('sales', {
            'id': saleId,
            'created_at': at.toUtc().toIso8601String(),
            'subtotal': subtotal,
            'discount': 0,
            'service': 0,
            'tax': tax,
            'tax_label': 'PB1 10%',
            'total': total,
            'payment_method': methods[rnd.nextInt(methods.length)],
            'paid': total,
            'change_amount': 0,
            'status': 'completed',
          });
          // ...baru anaknya
          for (final line in lines) {
            batch.insert('sale_items', line);
          }
          made++;
        }
      }
      await batch.commit(noResult: true);
    });

    DataEvents.salesChanged();
    return made;
  }

  static Future<void> clear() async {
    if (!kDebugMode) return;
    final db = await AppDatabase.instance.database;
    await db.delete('sales', where: "id LIKE 'demo-%'");
    DataEvents.salesChanged();
  }
}
