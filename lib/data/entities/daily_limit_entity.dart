import '../../models/daily_limit.dart';
import '../../utils/date_formats.dart';

class DailyLimitEntity {
  final int? id;
  final DateTime date;
  final int kcal;

  const DailyLimitEntity({this.id, required this.date, required this.kcal});

  factory DailyLimitEntity.fromMap(Map<String, Object?> map) {
    return DailyLimitEntity(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      kcal: map['kcal'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {'id': id, 'date': _dateString(date), 'kcal': kcal};
  }

  DailyLimit toModel() => DailyLimit(id: id, date: date, kcal: kcal);
}

String _dateString(DateTime date) => isoDate(startOfLocalDay(date));
