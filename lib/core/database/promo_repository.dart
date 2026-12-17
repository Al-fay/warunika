import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/models/promo.dart';

class DuplicateCodeException implements Exception {
  const DuplicateCodeException();
}

class PromoRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<Promo>> getAll({bool onlyActive = false}) async {
    final db = await _db;
    final rows = await db.query(
      'promos',
      where: onlyActive ? 'is_active = 1' : null, // dua teks tetap
      orderBy: 'code COLLATE NOCASE',
    );
    return rows.map(Promo.fromMap).toList();
  }

  Future<void> insert(Promo promo) async {
    final error = promo.validate();
    if (error != null) throw ArgumentError(error);

    final db = await _db;
    try {
      await db.insert('promos', promo.toMap());
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateCodeException();
      rethrow;
    }
  }

  Future<void> update(Promo promo) async {
    final error = promo.validate();
    if (error != null) throw ArgumentError(error);

    final db = await _db;
    try {
      await db.update(
        'promos',
        promo.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [promo.id],
      );
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateCodeException();
      rethrow;
    }
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('promos', where: 'id = ?', whereArgs: [id]);
  }
}
