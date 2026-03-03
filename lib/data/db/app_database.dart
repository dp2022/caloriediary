import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'migrations.dart';
import '../../utils/debug_log.dart';

final databaseProvider = Provider<Future<Database>>((ref) async {
  final db = await AppDatabase.open();
  ref.onDispose(db.dispose);
  return db;
});

class AppDatabase {
  static const _dbFileName = 'calorie_diary.db';

  static Future<Database> open() async {
    final path = await _resolvePath();
    logDebug('Opening database at $path');
    final db = sqlite3.open(path);
    db.execute('PRAGMA foreign_keys = ON;');
    _migrate(db, from: 0, to: AppMigrations.latest);
    return db;
  }

  static Future<String> _resolvePath() async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, _dbFileName);
  }

  static void _migrate(Database db, {required int from, required int to}) {
    db.execute('BEGIN');
    try {
      int current = _readStoredVersion(db) ?? from;
      while (current < to) {
        final next = current + 1;
        final step = AppMigrations.steps[next];
        if (step != null) {
          step(db);
        }
        current = next;
        _upsertMetadata(db, 'schema_version', '$current');
        _upsertMetadata(
          db,
          'last_migrated_at',
          DateTime.now().toIso8601String(),
        );
      }
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  static int? _readStoredVersion(Database db) {
    try {
      final result = db.select(
        'SELECT value FROM db_metadata WHERE key = ? LIMIT 1',
        ['schema_version'],
      );
      if (result.isEmpty) return null;
      final value = result.first['value'] as String?;
      return value != null ? int.tryParse(value) : null;
    } catch (_) {
      return null; // table may not exist yet
    }
  }

  static void _upsertMetadata(Database db, String key, String value) {
    db.execute(
      '''
      INSERT INTO db_metadata (key, value)
      VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value;
      ''',
      [key, value],
    );
  }
}
