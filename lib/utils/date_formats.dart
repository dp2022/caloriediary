String isoDate(DateTime date) => date.toIso8601String().substring(0, 10);

DateTime startOfLocalDay(DateTime date) =>
    DateTime(date.year, date.month, date.day);
