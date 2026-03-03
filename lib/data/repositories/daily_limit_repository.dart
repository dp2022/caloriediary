import 'package:sqlite3/sqlite3.dart';

import '../../models/daily_limit.dart';
import '../../utils/date_formats.dart';
import '../entities/daily_limit_entity.dart';

class DailyLimitRepository {
  final Database db;

  DailyLimitRepository(this.db);

  Future<void> upsert(DailyLimit limit) async {
    final entity = DailyLimitEntity(
      id: limit.id,
      date: limit.date,
      kcal: limit.kcal,
    );
    db.execute(
      '''
      INSERT INTO daily_limits (date, kcal)
      VALUES (?, ?)
      ON CONFLICT(date) DO UPDATE SET kcal = excluded.kcal
      ''',
      [isoDate(startOfLocalDay(entity.date)), entity.kcal],
    );
  }

  Future<DailyLimit?> findByDate(DateTime date) async {
    final rows = db.select(
      'SELECT * FROM daily_limits WHERE date = ? LIMIT 1',
      [isoDate(startOfLocalDay(date))],
    );
    if (rows.isEmpty) return null;
    return DailyLimitEntity.fromMap(rows.first).toModel();
  }
}
