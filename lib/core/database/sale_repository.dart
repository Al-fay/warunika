import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/models/app_notification.dart';
import 'package:warunika/models/pay_method.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/models/promo.dart';
import 'package:warunika/models/sale.dart';
import 'package:warunika/models/tax_settings.dart';

class CheckoutException implements Exception {
  const CheckoutException(this.message);
  final String message;

  @override
  String toString() => message;
}

class TotalChangedException extends CheckoutException {
  const TotalChangedException(this.newTotal)
    : super('Total pembayaran berubah. Periksa kembali sebelum membayar.');

  final int newTotal;
}

class SaleRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<Sale> checkout({
    required List<CartItem> cart,
    required String methodId,
    required int expectedTotal,
    String? promoId,
    int? paid,
  }) async {
    if (cart.isEmpty) throw const CheckoutException('Keranjang kosong');
    if (cart.any((i) => i.qty <= 0 || i.unitPrice < 0)) {
      throw const CheckoutException('Data keranjang tidak valid');
    }

    final need = <String, ({String name, int price, int qty})>{};
    for (final item in cart) {
      final p = item.product;
      final old = need[p.id];
      need[p.id] = (
        name: p.name,
        price: p.price,
        qty: (old?.qty ?? 0) + item.qty,
      );
    }

    final subtotal = cart.subtotal;
    final db = await _db;

    final sale = await db.transaction<Sale>((txn) async {
      final costs = <String, int?>{};

      // 1. Produk: masih ada, aktif, harga sama, stok cukup
      for (final e in need.entries) {
        final n = e.value;
        final rows = await txn.rawQuery(
          '''
          SELECT p.price, p.stock, p.cost, p.is_active, c.is_active AS category_active
          FROM products p
          JOIN categories c ON c.id = p.category_id
          WHERE p.id = ?
          ''',
          [e.key],
        );

        if (rows.isEmpty ||
            rows.first['is_active'] != 1 ||
            rows.first['category_active'] != 1) {
          throw CheckoutException('${n.name} sudah tidak tersedia');
        }
        final row = rows.first;
        if (row['price'] != n.price) {
          throw CheckoutException(
            'Harga ${n.name} berubah. Kembali ke kasir dan buat ulang pesanan',
          );
        }
        if ((row['stock'] as int) < n.qty) {
          throw CheckoutException('Stok ${n.name} tinggal ${row['stock']}');
        }

        costs[e.key] = row['cost'] as int?;
      }

      // 2. Pajak dan biaya layanan terbaru
      final settingRows = await txn.query('app_settings');
      final settings = TaxSettings.fromMap({
        for (final r in settingRows) r['key'] as String: r['value'] as String,
      });

      // 3. Promo: dibaca ulang dari database, tidak dipercaya dari layar
      Promo? promo;
      if (promoId != null) {
        final rows = await txn.query(
          'promos',
          where: 'id = ?',
          whereArgs: [promoId],
        );
        if (rows.isEmpty) throw CheckoutException('Promo tidak ditemukan');
        promo = Promo.fromMap(rows.first);
        if (!promo.isApplicable(subtotal)) {
          throw CheckoutException('Promo ${promo.code} tidak berlaku');
        }
      }

      // 4. Hitung ulang, lalu bandingkan dengan yang dilihat kasir
      final discount = promo?.discountFor(subtotal) ?? 0;
      final b = settings.calculate(subtotal: subtotal, discount: discount);
      if (b.total != expectedTotal) throw TotalChangedException(b.total);

      // 5. Metode pembayaran
      final methodRows = await txn.query(
        'payment_methods',
        where: 'id = ? AND is_active = 1',
        whereArgs: [methodId],
      );
      if (methodRows.isEmpty) {
        throw const CheckoutException('Metode pembayaran tidak tersedia');
      }
      final method = PayMethod.fromMap(methodRows.first);

      // 6. Uang diterima: hanya tunai yang punya kembalian
      final int paidAmount;
      if (method.isCash) {
        if (paid == null || paid < b.total) {
          throw const CheckoutException('Uang yang diterima kurang');
        }
        paidAmount = paid;
      } else {
        paidAmount = b.total;
      }

      // 7. Kurangi stok. WHERE stock >= ? membuat pengecekan dan pengurangan
      //    satu langkah, jadi dua kasir tidak bisa sama-sama menjual stok terakhir
      for (final e in need.entries) {
        final changed = await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?',
          [e.value.qty, e.key, e.value.qty],
        );
        if (changed == 0) {
          throw CheckoutException('Stok ${e.value.name} tidak cukup');
        }
      }

      for (final id in need.keys) {
        await NotificationRepository.syncStock(txn, id);
      }

      // 8. Catat transaksi. Nama dan harga disalin saat itu juga,
      //    jadi riwayat tidak berubah kalau produknya diedit atau dihapus
      final id = generateId();
      final now = DateTime.now().toUtc();

      await txn.insert('sales', {
        'id': id,
        'created_at': now.toIso8601String(),
        'subtotal': b.subtotal,
        'discount': b.discount,
        'discount_label': promo?.code,
        'service': b.service,
        'service_label': b.service > 0 ? b.serviceLabel : null,
        'tax': b.tax,
        'tax_label': b.tax > 0 ? b.taxLabel : null,
        'total': b.total,
        'payment_method': method.name,
        'paid': paidAmount,
        'change_amount': paidAmount - b.total,
      });

      final batch = txn.batch();
      for (final item in cart) {
        batch.insert('sale_items', {
          'id': generateId(),
          'sale_id': id,
          'product_id': item.product.id,
          'product_name': item.product.name,
          'unit_price': item.unitPrice,
          'unit_cost': costs[item.product.id],
          'qty': item.qty,
          'options_json': jsonEncode(item.options),
        });
      }
      await batch.commit(noResult: true);

      return Sale(
        id: id,
        createdAt: now,
        items: [
          for (final i in cart)
            SaleItem(
              productName: i.product.name,
              unitPrice: i.unitPrice,
              qty: i.qty,
              options: List.of(i.options),
            ),
        ],
        subtotal: b.subtotal,
        discount: b.discount,
        discountLabel: promo?.code,
        service: b.service,
        serviceLabel: b.service > 0 ? b.serviceLabel : null,
        tax: b.tax,
        taxLabel: b.tax > 0 ? b.taxLabel : null,
        total: b.total,
        paymentMethod: method.name,
        paid: paidAmount,
        change: paidAmount - b.total,
      );
    });

    // Stok berubah: kasir dan layar lain memuat ulang otomatis
    DataEvents.catalogChanged();
    DataEvents.notificationsChanged();
    DataEvents.salesChanged();
    return sale;
  }

  Future<List<Sale>> getByRange(DateTime from, DateTime to) async {
    final db = await _db;
    final start = from.toUtc().toIso8601String();
    final end = to.toUtc().toIso8601String();

    final saleRows = await db.query(
      'sales',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start, end],
      orderBy: 'created_at DESC',
    );
    if (saleRows.isEmpty) return [];

    final itemRows = await db.rawQuery(
      '''
    SELECT i.* FROM sale_items i
    JOIN sales s ON s.id = i.sale_id
    WHERE s.created_at >= ? AND s.created_at < ?
    ''',
      [start, end],
    );

    final bySale = <String, List<SaleItem>>{};
    for (final row in itemRows) {
      bySale
          .putIfAbsent(row['sale_id'] as String, () => [])
          .add(SaleItem.fromMap(row));
    }

    return [
      for (final s in saleRows)
        Sale.fromMap(s, bySale[s['id'] as String] ?? const []),
    ];
  }

  Future<int> voidSale(String saleId) async {
    final db = await _db;

    final lost = await db.transaction<int>((txn) async {
      final rows = await txn.query(
        'sales',
        columns: ['status', 'total'],
        where: 'id = ?',
        whereArgs: [saleId],
      );
      if (rows.isEmpty) {
        throw CheckoutException('Transaksi tidak ditemukan');
      }
      if (rows.first['status'] != 'completed') {
        throw const CheckoutException('Transaksi ini sudah dibatalkan');
      }

      final total = rows.first['total'] as int;
      final restored = <String>{};
      final changed = await txn.update(
        'sales',
        {
          'status': 'void',
          'voided_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: "id = ? AND status = 'completed'",
        whereArgs: [saleId],
      );
      if (changed != 1) {
        throw const CheckoutException('Transaksi ini sudah dibatalkan');
      }

      final items = await txn.query(
        'sale_items',
        columns: ['product_id', 'qty'],
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );

      var notRestored = 0;
      for (final item in items) {
        final productId = item['product_id'] as String?;
        final qty = item['qty'] as int;

        if (productId == null) {
          notRestored += qty;
          continue;
        }

        final updated = await txn.rawUpdate(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [qty, productId],
        );
        if (updated == 0) notRestored += qty;
        if (updated > 0) restored.add(productId);
      }

      for (final id in restored) {
        await NotificationRepository.syncStock(
          txn,
          id,
        ); // stok naik: notifikasi stok selesai
      }
      await NotificationRepository.add(
        txn,
        type: NotificationType.saleVoid,
        title: 'Transaksi dibatalkan',
        body: '#${saleId.substring(0, 8).toUpperCase()} • ${rupiah(total)}',
        targetId: saleId,
        dedupKey: 'void:$saleId',
      );
      return notRestored;
    });

    DataEvents.salesChanged();
    return lost;
  }
}
