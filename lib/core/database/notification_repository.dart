import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/core/database/report_repository.dart';
import 'package:warunika/core/utils/id.dart';
import 'package:warunika/models/app_notification.dart';
import 'package:warunika/models/sale.dart';

class NotificationRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  static const _keep = 200;

  /// Menambah notifikasi. Kalau [dedupKey] sudah ada, tidak dibuat dua kali
  static Future<void> add(
    DatabaseExecutor db, {
    required NotificationType type,
    required String title,
    String body = '',
    String? targetId,
    String? dedupKey,
  }) async {
    await db.insert('notifications', {
      'id': generateId(),
      'type': type.key,
      'title': title,
      'body': body.length > 160 ? body.substring(0, 160) : body,
      'target_id': targetId,
      'dedup_key': dedupKey,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    // Simpan 200 terbaru saja
    await db.rawDelete(
      'DELETE FROM notifications WHERE id NOT IN '
      '(SELECT id FROM notifications ORDER BY created_at DESC LIMIT ?)',
      [_keep],
    );
  }

  static Future<void> _resolve(DatabaseExecutor db, List<String> keys) {
    final marks = List.filled(keys.length, '?').join(',');
    return db.delete(
      'notifications',
      where: 'dedup_key IN ($marks)',
      whereArgs: keys,
    );
  }

  /// Dipanggil setiap stok sebuah produk mungkin berubah
  static Future<void> syncStock(DatabaseExecutor db, String productId) async {
    final lowKey = 'stock:$productId:low';
    final outKey = 'stock:$productId:out';

    final rows = await db.query(
      'products',
      columns: ['name', 'stock', 'is_active'],
      where: 'id = ?',
      whereArgs: [productId],
    );

    // Produk dihapus, nonaktif, atau stoknya sudah aman: notifikasinya selesai
    if (rows.isEmpty ||
        rows.first['is_active'] != 1 ||
        (rows.first['stock'] as int) > ReportRepository.lowStockThreshold) {
      await _resolve(db, [lowKey, outKey]);
      return;
    }

    final name = rows.first['name'] as String;
    final stock = rows.first['stock'] as int;

    if (stock == 0) {
      await add(
        db,
        type: NotificationType.outOfStock,
        title: 'Stok habis',
        body: '$name sudah habis',
        targetId: productId,
        dedupKey: outKey,
      );
      return;
    }

    await _resolve(db, [outKey]); // sudah diisi lagi, tidak lagi "habis"
    await add(
      db,
      type: NotificationType.lowStock,
      title: 'Stok menipis',
      body: '$name tinggal $stock',
      targetId: productId,
      dedupKey: lowKey,
    );
    // Sisa stok terus berubah. Isinya diperbarui, statusnya baca/belum tetap
    await db.update(
      'notifications',
      {'body': '$name tinggal $stock'},
      where: 'dedup_key = ?',
      whereArgs: [lowKey],
    );
  }

  Future<List<AppNotification>> getAll() async {
    final db = await _db;
    final rows = await db.query(
      'notifications',
      orderBy: 'created_at DESC',
      limit: 100,
    );
    return rows.map(AppNotification.fromMap).toList();
  }

  Future<int> unreadCount() async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM notifications WHERE read_at IS NULL',
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> markRead(String id) async {
    final db = await _db;
    await db.update(
      'notifications',
      {'read_at': DateTime.now().toUtc().toIso8601String()},
      where: 'id = ? AND read_at IS NULL',
      whereArgs: [id],
    );
    DataEvents.notificationsChanged();
  }

  Future<void> markAllRead() async {
    final db = await _db;
    await db.update('notifications', {
      'read_at': DateTime.now().toUtc().toIso8601String(),
    }, where: 'read_at IS NULL');
    DataEvents.notificationsChanged();
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('notifications', where: 'id = ?', whereArgs: [id]);
    DataEvents.notificationsChanged();
  }

  Future<void> clearRead() async {
    final db = await _db;
    await db.delete('notifications', where: 'read_at IS NOT NULL');
    DataEvents.notificationsChanged();
  }

  /// Produk yang sudah rendah sebelum fitur ini ada ikut dicek saat aplikasi dibuka
  Future<void> syncAllStock() async {
    final db = await _db;
    final rows = await db.query(
      'products',
      columns: ['id'],
      where: 'is_active = 1 AND stock <= ?',
      whereArgs: [ReportRepository.lowStockThreshold],
    );

    await db.transaction((txn) async {
      for (final r in rows) {
        await syncStock(txn, r['id'] as String);
      }
    });
    DataEvents.notificationsChanged();
  }

  Future<void> notifyPrintFailed(Sale sale, String reason) async {
    final db = await _db;
    await add(
      db,
      type: NotificationType.printFailed,
      title: 'Struk gagal dicetak',
      body: '${sale.shortId}: $reason',
      targetId: sale.id,
      dedupKey: 'print:${sale.id}',
    );
    DataEvents.notificationsChanged();
  }
}
