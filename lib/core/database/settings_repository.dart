import 'package:sqflite/sqflite.dart';
import 'package:warunika/core/database/app_database.dart';
import 'package:warunika/core/database/data_events.dart';
import 'package:warunika/models/receipt_settings.dart';
import 'package:warunika/models/tax_settings.dart';
import 'package:warunika/models/store_profile.dart';
import 'package:warunika/models/notify_settings.dart';

class SettingsRepository {
  Future<Database> get _db => AppDatabase.instance.database;

  Future<Map<String, String>> getAll() async {
    final db = await _db;
    final rows = await db.query('app_settings');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<void> _writeAll(Map<String, String> values) async {
    final db = await _db;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final entry in values.entries) {
        batch.insert('app_settings', {
          'key': entry.key,
          'value': entry.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
    DataEvents.settingChanged();
  }

  Future<TaxSettings> getTaxSettings() async =>
      TaxSettings.fromMap(await _readAll());

  Future<void> saveTaxSettings(TaxSettings settings) async {
    final error = settings.validate();
    if (error != null) throw ArgumentError(error);
    await _writeAll(settings.toMap());
  }

  Future<ReceiptSettings> getReceiptSettings() async =>
      ReceiptSettings.fromMap(await _readAll());

  Future<void> saveReceiptSettings(ReceiptSettings settings) async {
    final error = settings.validate();
    if (error != null) throw ArgumentError(error);
    await _writeAll(settings.toMap());
  }

  Future<Map<String, String>> _readAll() async {
    final db = await _db;
    final rows = await db.query('app_settings');
    return {
      for (final row in rows) row['key'] as String: row['value'] as String,
    };
  }

  Future<StoreProfile> getStoreProfile() async =>
      StoreProfile.fromMap(await _readAll());

  Future<void> saveStoreProfile(StoreProfile profile) async {
    final error = profile.validate();
    if (error != null) throw ArgumentError(error);
    await _writeAll(profile.toMap());
  }

  Future<NotifySettings> getNotifySettings() async =>
      NotifySettings.fromMap(await _readAll());

  Future<void> saveNotifySettings(NotifySettings settings) =>
      _writeAll(settings.toMap());
}
