import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/models/category.dart';

class DuplicateNameException implements Exception {
  const DuplicateNameException();
}

class CategoryInUseException implements Exception {
  const CategoryInUseException();
}

class CategoryRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<Category>> getAll() async {
    final db = await _db;

    final rows = await db.rawQuery('''
      SELECT c.id, c.name, c.icon, c.tone, COUNT(p.id) AS product_count
      FROM categories c
      LEFT JOIN products p ON p.category_id = c.id
      GROUP BY c.id
      ORDER BY c.name COLLATE NOCASE
    ''');

    return rows.map(Category.fromMap).toList();
  }
}
