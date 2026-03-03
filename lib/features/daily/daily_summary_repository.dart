import 'package:sqlite3/sqlite3.dart';

import '../../utils/date_formats.dart';
import 'daily_summary.dart';

class DailySummaryRepository {
  final Database db;

  const DailySummaryRepository(this.db);

  Future<DailySummary> summaryFor(DateTime date) async {
    final dateStr = _dateString(date);
    final totals = db.select(
      '''
      SELECT
        IFNULL(SUM(ROUND(energy_kcal)), 0) AS energy_kcal,
        IFNULL(SUM(carbs), 0) AS carbs,
        IFNULL(SUM(sugars), 0) AS sugars,
        IFNULL(SUM(protein), 0) AS protein,
        IFNULL(SUM(fat), 0) AS fat,
        IFNULL(SUM(fiber), 0) AS fiber,
        IFNULL(SUM(salt), 0) AS salt
      FROM diary_entries
      WHERE local_date = ?
    ''',
      [dateStr],
    );

    var limitRow = db.select(
      'SELECT kcal FROM daily_limits WHERE date <= ? ORDER BY date DESC LIMIT 1',
      [dateStr],
    );
    if (limitRow.isEmpty) {
      limitRow = db.select(
        'SELECT kcal FROM daily_limits ORDER BY date DESC LIMIT 1',
      );
    }

    final row = totals.first;
    return DailySummary(
      date: date,
      energyKcal: (row['energy_kcal'] as num?)?.toDouble() ?? 0,
      carbs: (row['carbs'] as num?)?.toDouble() ?? 0,
      sugars: (row['sugars'] as num?)?.toDouble() ?? 0,
      protein: (row['protein'] as num?)?.toDouble() ?? 0,
      fat: (row['fat'] as num?)?.toDouble() ?? 0,
      fiber: (row['fiber'] as num?)?.toDouble() ?? 0,
      salt: (row['salt'] as num?)?.toDouble() ?? 0,
      limitKcal: limitRow.isNotEmpty ? limitRow.first['kcal'] as int : null,
    );
  }
}

String _dateString(DateTime date) => isoDate(startOfLocalDay(date));
