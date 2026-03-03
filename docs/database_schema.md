# Database Schema (SQLite, version 1)

## Tables
- `db_metadata`: stores `schema_version` and `last_migrated_at` for upgrade checks.
- `ingredients`: base product data with macros per 100g/100ml and favorite flag.
- `ingredient_units`: extra units per ingredient (cup, tbsp, piece, etc.) with conversion to grams or milliliters; mandatory rows for 100g and/or 100ml.
- `meals`: meal definitions with favorite flag.
- `meal_items`: links meals to ingredient portions, storing both the chosen unit and resolved grams/ml for stability.
- `meal_units`: optional serving sizes for meals (e.g., portion, slice) with grams/ml equivalents.
- `daily_limits`: kcal limit per calendar day; retains historical limits.
- `diary_entries`: logged consumption with macro snapshot at log time and the day-limit snapshot.

## SQL (v1 creation)
```sql
CREATE TABLE db_metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

INSERT OR IGNORE INTO db_metadata (key, value) VALUES ('schema_version', '1');
INSERT OR IGNORE INTO db_metadata (key, value) VALUES ('last_migrated_at', datetime('now'));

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
CREATE INDEX idx_ingredients_name ON ingredients(name COLLATE NOCASE);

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
CREATE INDEX idx_ingredient_units_ing ON ingredient_units(ingredient_id);

CREATE TABLE meals (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  is_favorite INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_meals_name ON meals(name COLLATE NOCASE);

CREATE TABLE meal_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  meal_id INTEGER NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id),
  ingredient_unit_id INTEGER REFERENCES ingredient_units(id),
  quantity REAL NOT NULL, -- amount in the chosen unit
  grams REAL,             -- resolved grams for snapshotting and recalculation safety
  milliliters REAL,
  position INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX idx_meal_items_meal ON meal_items(meal_id);

CREATE TABLE meal_units (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  meal_id INTEGER NOT NULL REFERENCES meals(id) ON DELETE CASCADE,
  label TEXT NOT NULL,
  grams REAL,
  milliliters REAL,
  is_default INTEGER NOT NULL DEFAULT 0,
  UNIQUE(meal_id, label)
);
CREATE INDEX idx_meal_units_meal ON meal_units(meal_id);

CREATE TABLE daily_limits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  date TEXT NOT NULL UNIQUE, -- YYYY-MM-DD
  kcal INTEGER NOT NULL
);

CREATE TABLE diary_entries (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  entry_date TEXT NOT NULL, -- YYYY-MM-DD
  entry_type TEXT NOT NULL CHECK(entry_type IN ('ingredient', 'meal')),
  item_id INTEGER NOT NULL, -- FK to ingredients/meals by convention
  unit_label TEXT,
  amount REAL NOT NULL,     -- amount in the chosen unit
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
  day_limit_kcal_snapshot INTEGER, -- limit effective for that day
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_diary_entries_date ON diary_entries(entry_date);
CREATE INDEX idx_diary_entries_type_id ON diary_entries(entry_type, item_id);
```

### Notes
- Always create two mandatory units per ingredient where applicable: `100g` (unit_type `weight`, grams = 100, is_default = 1) and, for liquids, `100ml` (unit_type `volume`, milliliters = 100, is_default = 1). Additional units store their gram/ml equivalents for conversion.
- `meal_items` keep resolved grams/ml to remain consistent even if ingredient units change later; diary entries snapshot fully computed macros and the day-limit in effect at log time.
- Favorites are stored as boolean flags on `ingredients` and `meals`; sorting can prioritize them.

## Migration / Versioning
- Hardcode `kDbVersion = 1` (increment on schema changes). On startup, read `schema_version` from `db_metadata`; if absent, treat as 0.
- Apply migrations sequentially up to `kDbVersion`, updating `db_metadata.schema_version` and `last_migrated_at` after each step in a transaction.
- Use `sqflite` for Android/iOS and `sqflite_common_ffi` for Linux desktop; wrap both behind a single database provider (Riverpod) to keep API identical across platforms.

### Pseudocode for open/upgrade
```dart
const kDbVersion = 1;

Future<Database> openAppDb() async {
  final path = await _resolveDbPath(); // platform-specific path_provider or ffi in temp for tests
  return openDatabase(
    path,
    version: kDbVersion,
    onCreate: (db, _) async => _migrate(db, from: 0, to: kDbVersion),
    onUpgrade: (db, oldVersion, newVersion) async =>
        _migrate(db, from: oldVersion, to: newVersion),
  );
}

Future<void> _migrate(Database db, {required int from, required int to}) async {
  await db.transaction((txn) async {
    int current = await _readStoredVersion(txn) ?? from;
    while (current < to) {
      final next = current + 1;
      await _applyMigration(txn, next);
      current = next;
      await txn.update(
        'db_metadata',
        {'value': '$current', 'last_migrated_at': DateTime.now().toIso8601String()},
        where: 'key = ?',
        whereArgs: ['schema_version'],
      );
    }
  });
}
```
