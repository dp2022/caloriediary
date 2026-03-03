import 'package:sqlite3/sqlite3.dart';

import '../../utils/date_formats.dart';

typedef Migration = void Function(Database db);

class AppMigrations {
  static const int latest = 3;

  static final Map<int, Migration> steps = {1: _v1, 2: _v2, 3: _v3};

  static void _v1(Database db) {
    db.execute('''
      CREATE TABLE db_metadata (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    db.execute('''
      INSERT OR IGNORE INTO db_metadata (key, value)
      VALUES ('schema_version', '1');
    ''');

    db.execute('''
      INSERT OR IGNORE INTO db_metadata (key, value)
      VALUES ('last_migrated_at', datetime('now'));
    ''');

    db.execute('''
      CREATE TABLE ingredients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        ean TEXT,
        base_unit TEXT NOT NULL CHECK(base_unit IN ('weight', 'volume')),
        energy_kcal_per_100 REAL NOT NULL,
        energy_kj_per_100 REAL NOT NULL,
        fat_per_100 REAL NOT NULL,
        sat_fat_per_100 REAL NOT NULL,
        carbs_per_100 REAL NOT NULL,
        sugars_per_100 REAL NOT NULL,
        fiber_per_100 REAL NOT NULL,
        protein_per_100 REAL NOT NULL,
        salt_per_100 REAL NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        updated_at TEXT NOT NULL DEFAULT (datetime('now')),
        UNIQUE(ean)
      );
    ''');
    db.execute(
      'CREATE INDEX idx_ingredients_name ON ingredients(name COLLATE NOCASE);',
    );

    db.execute('''
      CREATE TABLE ingredient_units (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        unit_type TEXT NOT NULL CHECK(unit_type IN ('weight', 'volume', 'count')),
        grams REAL,
        milliliters REAL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        UNIQUE(ingredient_id, label)
      );
    ''');
    db.execute(
      'CREATE INDEX idx_ingredient_units_ing ON ingredient_units(ingredient_id);',
    );

    db.execute('''
      CREATE TABLE meals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (datetime('now')),
        updated_at TEXT NOT NULL DEFAULT (datetime('now'))
      );
    ''');
    db.execute('CREATE INDEX idx_meals_name ON meals(name COLLATE NOCASE);');

    db.execute('''
      CREATE TABLE meal_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        meal_id INTEGER NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
        ingredient_id INTEGER NOT NULL REFERENCES ingredients(id),
        ingredient_unit_id INTEGER REFERENCES ingredient_units(id),
        quantity REAL NOT NULL,
        grams REAL,
        milliliters REAL,
        position INTEGER NOT NULL DEFAULT 0
      );
    ''');
    db.execute('CREATE INDEX idx_meal_items_meal ON meal_items(meal_id);');

    db.execute('''
      CREATE TABLE meal_units (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        meal_id INTEGER NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        grams REAL,
        milliliters REAL,
        is_default INTEGER NOT NULL DEFAULT 0,
        UNIQUE(meal_id, label)
      );
    ''');
    db.execute('CREATE INDEX idx_meal_units_meal ON meal_units(meal_id);');

    db.execute('''
      CREATE TABLE daily_limits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        kcal INTEGER NOT NULL
      );
    ''');

    db.execute('''
      CREATE TABLE diary_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_date TEXT NOT NULL,
        entry_datetime_utc TEXT NOT NULL DEFAULT (datetime('now')),
        local_date TEXT NOT NULL,
        entry_type TEXT NOT NULL CHECK(entry_type IN ('ingredient', 'meal')),
        item_id INTEGER NOT NULL,
        unit_label TEXT,
        amount REAL NOT NULL,
        grams REAL,
        milliliters REAL,
        energy_kcal REAL NOT NULL,
        energy_kj REAL NOT NULL,
        fat REAL NOT NULL,
        sat_fat REAL NOT NULL,
        carbs REAL NOT NULL,
        sugars REAL NOT NULL,
        fiber REAL NOT NULL,
        protein REAL NOT NULL,
        salt REAL NOT NULL,
        day_limit_kcal_snapshot INTEGER,
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
      );
    ''');
    db.execute(
      'CREATE INDEX idx_diary_entries_date ON diary_entries(entry_date);',
    );
    db.execute(
      'CREATE INDEX idx_diary_entries_local_date ON diary_entries(local_date);',
    );
    db.execute(
      'CREATE INDEX idx_diary_entries_type_id ON diary_entries(entry_type, item_id);',
    );
  }

  static void _v2(Database db) {
    final today = isoDate(DateTime.now());
    db.execute(
      'INSERT OR IGNORE INTO daily_limits (date, kcal) VALUES (?, ?);',
      [today, 2000],
    );
  }

  static void _v3(Database db) {
    bool hasColumn(String table, String column) {
      final result = db.select('PRAGMA table_info($table);');
      for (final row in result) {
        final name = row['name'] as String?;
        if (name == column) return true;
      }
      return false;
    }

    if (!hasColumn('diary_entries', 'entry_datetime_utc')) {
      db.execute(
        'ALTER TABLE diary_entries ADD COLUMN entry_datetime_utc TEXT;',
      );
    }
    if (!hasColumn('diary_entries', 'local_date')) {
      db.execute('ALTER TABLE diary_entries ADD COLUMN local_date TEXT;');
    }

    db.execute('''
      UPDATE diary_entries
      SET entry_datetime_utc = entry_date || 'T00:00:00.000Z',
          local_date = entry_date
      WHERE entry_datetime_utc IS NULL OR local_date IS NULL
      ''');

    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_diary_entries_local_date ON diary_entries(local_date);',
    );
  }
}
