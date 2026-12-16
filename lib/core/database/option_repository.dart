import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/models/product_option.dart';

class OptionRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<List<OptionGroup>> getByProduct(String productId) async {
    final db = await _db;

    final groupRows = await db.query(
      'option_groups',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'sort_order',
    );
    if (groupRows.isEmpty) return [];

    final ids = groupRows.map((g) => g['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(',');

    final choiceRows = await db.query(
      'option_choices',
      where: 'group_id IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'sort_order',
    );

    final byGroup = <String, List<OptionChoice>>{};
    for (final row in choiceRows) {
      byGroup
          .putIfAbsent(row['group_id'] as String, () => [])
          .add(OptionChoice.fromMap(row));
    }

    return [
      for (final g in groupRows)
        OptionGroup.fromMap(g, byGroup[g['id'] as String] ?? const []),
    ];
  }

  Future<void> replaceForProduct(
    String productId,
    List<OptionGroup> groups,
  ) async {
    for (final g in groups) {
      final error = g.validate();
      if (error != null) throw ArgumentError(error);
    }

    final db = await _db;

    await db.transaction((txn) async {
      await txn.delete(
        'option_groups',
        where: 'product_id = ?',
        whereArgs: [productId],
      );

      final batch = txn.batch();
      for (var i = 0; i < groups.length; i++) {
        final g = groups[i];
        batch.insert(
          'option_groups',
          g.toMap(productId: productId, sortOrder: i),
        );

        for (var j = 0; j < g.choices.length; j++) {
          batch.insert(
            'option_choices',
            g.choices[j].toMap(groupId: g.id, sortOrder: j),
          );
        }
      }
      await batch.commit(noResult: true);
    });

    DataEvents.catalogChanged();
  }
}
