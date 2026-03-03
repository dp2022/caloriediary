class DailySummary {
  final DateTime date;
  final double energyKcal;
  final int? limitKcal;
  final double carbs;
  final double sugars;
  final double protein;
  final double fat;
  final double fiber;
  final double salt;

  const DailySummary({
    required this.date,
    required this.energyKcal,
    required this.limitKcal,
    required this.carbs,
    required this.sugars,
    required this.protein,
    required this.fat,
    required this.fiber,
    required this.salt,
  });
}
