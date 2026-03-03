class Nutrients {
  final double energyKcal;
  final double energyKj;
  final double fat;
  final double saturatedFat;
  final double carbs;
  final double sugars;
  final double fiber;
  final double protein;
  final double salt;

  const Nutrients({
    required this.energyKcal,
    required this.energyKj,
    required this.fat,
    required this.saturatedFat,
    required this.carbs,
    required this.sugars,
    required this.fiber,
    required this.protein,
    required this.salt,
  });

  Nutrients scaled(double factor) {
    return Nutrients(
      energyKcal: energyKcal * factor,
      energyKj: energyKj * factor,
      fat: fat * factor,
      saturatedFat: saturatedFat * factor,
      carbs: carbs * factor,
      sugars: sugars * factor,
      fiber: fiber * factor,
      protein: protein * factor,
      salt: salt * factor,
    );
  }
}
