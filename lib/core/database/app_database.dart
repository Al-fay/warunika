import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _fileName = 'warunika.db';
  static const _version = 2;

  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), _fileName);

    return openDatabase(
      path,
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
    CREATE TABLE categories (
      id        TEXT NOT NULL PRIMARY KEY,
      name      TEXT NOT NULL UNIQUE COLLATE NOCASE,
      icon      TEXT NOT NULL,
      tone      TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
    )
  ''');

    await db.execute('''
    CREATE TABLE products (
      id          TEXT NOT NULL PRIMARY KEY,
      name        TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      category_id TEXT NOT NULL
                  REFERENCES categories(id) ON DELETE RESTRICT,
      price       INTEGER NOT NULL CHECK (price >= 0),
      stock       INTEGER NOT NULL CHECK (stock >= 0),
      barcode     TEXT UNIQUE,
      image_url   TEXT,
      is_active   INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
    )
  ''');

    await db.execute(
      'CREATE INDEX idx_products_category ON products(category_id)',
    );

    await _createOptionTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _migrateToV2(db);
  }

  Future<void> _migrateToV2(Database db) async {
    await db.execute('''
    ALTER TABLE categories
    ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1
    CHECK (is_active IN (0, 1))
  ''');
    await db.execute('''
    ALTER TABLE products
    ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1
    CHECK (is_active IN (0, 1))
  ''');

    await _createOptionTables(db);
  }

  Future<void> _createOptionTables(Database db) async {
    await db.execute('''
    CREATE TABLE option_groups (
      id             TEXT NOT NULL PRIMARY KEY,
      product_id     TEXT NOT NULL
                     REFERENCES products(id) ON DELETE CASCADE,
      name           TEXT NOT NULL,
      is_required    INTEGER NOT NULL DEFAULT 0 CHECK (is_required IN (0, 1)),
      allow_multiple INTEGER NOT NULL DEFAULT 0 CHECK (allow_multiple IN (0, 1)),
      sort_order     INTEGER NOT NULL DEFAULT 0
    )
  ''');

    await db.execute('''
    CREATE TABLE option_choices (
      id          TEXT NOT NULL PRIMARY KEY,
      group_id    TEXT NOT NULL
                  REFERENCES option_groups(id) ON DELETE CASCADE,
      name        TEXT NOT NULL,
      extra_price INTEGER NOT NULL DEFAULT 0 CHECK (extra_price >= 0),
      is_default  INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
      sort_order  INTEGER NOT NULL DEFAULT 0
    )
  ''');

    await db.execute(
      'CREATE INDEX idx_option_groups_product ON option_groups(product_id)',
    );
    await db.execute(
      'CREATE INDEX idx_option_choices_group ON option_choices(group_id)',
    );
  }
}
