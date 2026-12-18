class AnalysisRecord {
  final String id;
  final DateTime createdAt;
  final double bfp;
  final double fatMassKg;
  final double leanMassKg;
  final double waistCm;
  final double hipCm;
  final double neckCm;
  final String physiqueType;
  final String visualObservations;
  final Map<String, dynamic> macros;
  final String mealPlan;
  final String? workoutPlan;
  final String annotatedImageBase64;

  const AnalysisRecord({
    required this.id,
    required this.createdAt,
    required this.bfp,
    required this.fatMassKg,
    required this.leanMassKg,
    required this.waistCm,
    required this.hipCm,
    required this.neckCm,
    required this.physiqueType,
    required this.visualObservations,
    required this.macros,
    required this.mealPlan,
    required this.workoutPlan,
    required this.annotatedImageBase64,
  });

  AnalysisRecord copyWith({
    String? id,
    DateTime? createdAt,
    double? bfp,
    double? fatMassKg,
    double? leanMassKg,
    double? waistCm,
    double? hipCm,
    double? neckCm,
    String? physiqueType,
    String? visualObservations,
    Map<String, dynamic>? macros,
    String? mealPlan,
    String? workoutPlan,
    String? annotatedImageBase64,
  }) {
    return AnalysisRecord(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      bfp: bfp ?? this.bfp,
      fatMassKg: fatMassKg ?? this.fatMassKg,
      leanMassKg: leanMassKg ?? this.leanMassKg,
      waistCm: waistCm ?? this.waistCm,
      hipCm: hipCm ?? this.hipCm,
      neckCm: neckCm ?? this.neckCm,
      physiqueType: physiqueType ?? this.physiqueType,
      visualObservations: visualObservations ?? this.visualObservations,
      macros: macros == null
          ? Map<String, dynamic>.unmodifiable(this.macros)
          : Map<String, dynamic>.unmodifiable(macros),
      mealPlan: mealPlan ?? this.mealPlan,
      workoutPlan: workoutPlan ?? this.workoutPlan,
      annotatedImageBase64: annotatedImageBase64 ?? this.annotatedImageBase64,
    );
  }
}
