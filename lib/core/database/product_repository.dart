import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/notification_repository.dart';
import 'package:warunika/models/product.dart';
import 'package:warunika/core/database/data_events.dart';

class DuplicateBarcodeException implements Exception {
  const DuplicateBarcodeException();
}

class ProductRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  static const _selectWithCategory = '''
    SELECT p.*, c.name AS category_name
    FROM products p
    JOIN categories c ON c.id = p.category_id
  ''';

  String _escapeLike(String input) => input
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  Future<List<Product>> getAll() async {
    final db = await _db;
    final rows = await db.rawQuery(
      '$_selectWithCategory ORDER BY p.name COLLATE NOCASE',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<Product>> search({
    String query = '',
    String? categoryId,
    bool onlyActive = false,
  }) async {
    final db = await _db;
    final conditions = <String>[];
    final args = <Object?>[];

    final q = query.trim();
    if (q.isNotEmpty) {
      final pattern = '%${_escapeLike(q)}%';
      conditions.add(
        r"(p.name LIKE ? ESCAPE '\' OR p.barcode LIKE ? ESCAPE '\')",
      );
      args
        ..add(pattern)
        ..add(pattern);
    }

    if (categoryId != null) {
      conditions.add('p.category_id = ?');
      args.add(categoryId);
    }

    if (onlyActive) conditions.add('p.is_active = 1 AND c.is_active = 1');

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final rows = await db.rawQuery(
      '$_selectWithCategory $where ORDER BY p.name COLLATE NOCASE',
      args,
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<int> count() async {
    final db = await _db;
    final rows = await db.rawQuery('SELECT COUNT(*) FROM products');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<Product?> getByBarcode(
    String barcode, {
    bool onlyActive = false,
  }) async {
    final db = await _db;
    final extra = onlyActive ? 'AND p.is_active = 1 AND c.is_active = 1' : '';

    final rows = await db.rawQuery(
      '$_selectWithCategory WHERE p.barcode = ? $extra LIMIT 1',
      [barcode],
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Map<String, Object?> _clean(Product product) {
    final map = product.toMap();
    final barcode = (map['barcode'] as String?)?.trim();
    map['barcode'] = (barcode == null || barcode.isEmpty) ? null : barcode;
    return map;
  }

  Future<void> insert(Product product) async {
    final db = await _db;
    try {
      await db.insert('products', _clean(product));
      DataEvents.catalogChanged();
      await NotificationRepository.syncStock(db, product.id);
      DataEvents.notificationsChanged();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateBarcodeException();
      rethrow;
    }
  }

  Future<void> update(Product product) async {
    final db = await _db;
    final map = _clean(product)..remove('id');

    try {
      await db.update(
        'products',
        map,
        where: 'id = ?',
        whereArgs: [product.id],
      );
      DataEvents.catalogChanged();
      await NotificationRepository.syncStock(db, product.id);
      DataEvents.notificationsChanged();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateBarcodeException();
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
    DataEvents.catalogChanged();
    await NotificationRepository.syncStock(db, id);
    DataEvents.notificationsChanged();
  }
}
