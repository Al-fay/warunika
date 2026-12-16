import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/models/category.dart';
import 'package:warunika/core/database/data_events.dart';

class DuplicateNameException implements Exception {
  const DuplicateNameException();
}

class CategoryInUseException implements Exception {
  const CategoryInUseException();
}

class CategoryRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<Category>> getAll({bool onlyActive = false}) async {
    final db = await _db;

    final where = onlyActive ? 'WHERE c.is_active = 1' : '';
    final productFilter = onlyActive ? 'AND p.is_active = 1' : '';

    final rows = await db.rawQuery('''
      SELECT c.id, c.name, c.icon, c.tone, c.is_active,
       COUNT(p.id) AS product_count
      FROM categories c
      LEFT JOIN products p ON p.category_id = c.id $productFilter
      $where
      GROUP BY c.id
      ORDER BY c.name COLLATE NOCASE
    ''');

    return rows.map(Category.fromMap).toList();
  }

  Future<void> insert(Category category) async {
    final db = await _db;

    try {
      await db.insert('categories', category.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateNameException();
      rethrow;
    }
  }

  Future<void> update(Category category) async {
    final db = await _db;

    try {
      await db.update(
        'categories',
        category.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [category.id],
      );
      DataEvents.catalogChanged();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateNameException();
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    final db = await _db;

    try {
      await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    } on DatabaseException catch (e) {
      if (e.toString().contains('FOREIGN KEY')) {
        throw const CategoryInUseException();
      }
      rethrow;
    }
  }

  Future<bool> nameExists(String name, {String? exceptedId}) async {
    final db = await _db;

    final rows = await db.query(
      'categories',
      columns: ['id'],
      where: exceptedId == null
          ? 'name = ? COLLATE NOCASE'
          : 'name = ? COLLATE NOCASE AND id != ?',
      whereArgs: exceptedId == null ? [name] : [name, exceptedId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
