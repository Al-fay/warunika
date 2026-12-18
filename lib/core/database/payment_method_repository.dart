import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/models/pay_method.dart';

class DuplicateMethodException implements Exception {
  const DuplicateMethodException();
}

class LastActiveMethodException implements Exception {
  const LastActiveMethodException();
}

class PaymentMethodRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<PayMethod>> getAll({bool onlyActive = false}) async {
    final db = await _db;
    final rows = await db.query(
      'payment_methods',
      where: onlyActive ? 'is_active = 1' : null,
      orderBy: 'sort_order, name COLLATE NOCASE',
    );
    return rows.map(PayMethod.fromMap).toList();
  }

  Future<void> _ensureAnotherActive(
    DatabaseExecutor db,
    String exceptId,
  ) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM payment_methods WHERE is_active = 1 AND id != ?',
      [exceptId],
    );
    if ((Sqflite.firstIntValue(rows) ?? 0) == 0) {
      throw const LastActiveMethodException();
    }
  }

  Future<void> insert(PayMethod method) async {
    final error = method.validate();
    if (error != null) throw ArgumentError(error);

    final db = await _db;
    try {
      await db.transaction((txn) async {
        final rows = await txn.rawQuery(
          'SELECT COALESCE(MAX(sort_order), -1) + 1 FROM payment_methods',
        );
        final next = Sqflite.firstIntValue(rows) ?? 0;

        await txn.insert('payment_methods', {
          ...method.toMap(),
          'sort_order': next,
        });
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateMethodException();
      rethrow;
    }

    DataEvents.settingChanged();
  }

  Future<void> update(PayMethod method) async {
    final error = method.validate();
    if (error != null) throw ArgumentError(error);

    final db = await _db;
    try {
      await db.transaction((txn) async {
        if (!method.isActive) {
          final current = await txn.query(
            'payment_methods',
            columns: ['is_active'],
            where: 'id = ?',
            whereArgs: [method.id],
          );
          if (current.isNotEmpty && current.first['is_active'] == 1) {
            await _ensureAnotherActive(txn, method.id);
          }
        }

        await txn.update(
          'payment_methods',
          method.toMap()..remove('id'),
          where: 'id = ?',
          whereArgs: [method.id],
        );
      });
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const DuplicateMethodException();
      rethrow;
    }

    DataEvents.settingChanged();
  }

  Future<void> delete(String id) async {
    final db = await _db;

    await db.transaction((txn) async {
      final current = await txn.query(
        'payment_methods',
        columns: ['is_active'],
        where: 'id = ?',
        whereArgs: [id],
      );
      if (current.isNotEmpty && current.first['is_active'] == 1) {
        await _ensureAnotherActive(txn, id);
      }
      await txn.delete('payment_methods', where: 'id = ?', whereArgs: [id]);
    });

    DataEvents.settingChanged();
  }
}
