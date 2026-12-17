import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/models/tax_settings.dart';

class SettingsRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<Map<String, String>> _readAll() async {
    final db = await _db;
    final rows = await db.query('app_settings');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<TaxSettings> getTaxSettings() async {
    return TaxSettings.fromMap(await _readAll());
  }

  Future<void> saveTaxSettings(TaxSettings settings) async {
    final error = settings.validate();
    if (error != null) throw ArgumentError(error);

    final db = await _db;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final entry in settings.toMap().entries) {
        batch.insert('app_settings', {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });

    DataEvents.settingChanged();
  }
}
