import 'dart:convert';

import 'analysis_record.dart';

class AnalysisDto {
  final String annotatedImageBase64;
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

  const AnalysisDto({
    required this.annotatedImageBase64,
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
  });

  factory AnalysisDto.fromJson(Map<String, dynamic> json) {
    return AnalysisDto(
      annotatedImageBase64: json['annotated_image_base64'] as String,
      bfp: (json['bfp'] as num).toDouble(),
      fatMassKg: (json['fat_mass_kg'] as num).toDouble(),
      leanMassKg: (json['lean_mass_kg'] as num).toDouble(),
      waistCm: (json['waist_cm'] as num).toDouble(),
      hipCm: (json['hip_cm'] as num).toDouble(),
      neckCm: (json['neck_cm'] as num).toDouble(),
      physiqueType: json['physique_type']?.toString() ?? 'Normal',
      visualObservations:
          json['visual_observations']?.toString() ??
          'Observațiile vizuale AI nu sunt disponibile.',
      macros: Map<String, dynamic>.from(json['macros'] as Map),
      mealPlan: json['meal_plan'] as String,
      workoutPlan: json['workout_plan'] as String?,
    );
  }

  AnalysisRecord toRecord(String id) {
    return AnalysisRecord(
      id: id,
      createdAt: DateTime.now(),
      bfp: bfp,
      fatMassKg: fatMassKg,
      leanMassKg: leanMassKg,
      waistCm: waistCm,
      hipCm: hipCm,
      neckCm: neckCm,
      physiqueType: physiqueType,
      visualObservations: visualObservations,
      macros: Map<String, dynamic>.unmodifiable(macros),
      mealPlan: mealPlan,
      workoutPlan: workoutPlan,
      annotatedImageBase64: annotatedImageBase64,
    );
  }

  static AnalysisRecord recordFromDatabase(Map<String, Object?> row) {
    return AnalysisRecord(
      id: row['id'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      bfp: (row['bfp'] as num).toDouble(),
      fatMassKg: (row['fat_mass_kg'] as num).toDouble(),
      leanMassKg: (row['lean_mass_kg'] as num).toDouble(),
      waistCm: (row['waist_cm'] as num).toDouble(),
      hipCm: (row['hip_cm'] as num).toDouble(),
      neckCm: (row['neck_cm'] as num).toDouble(),
      physiqueType: row['physique_type'] as String? ?? 'Normal',
      visualObservations:
          row['visual_observations'] as String? ??
          'Observațiile vizuale AI nu sunt disponibile.',
      macros: Map<String, dynamic>.unmodifiable(
        jsonDecode(row['macros_json'] as String) as Map,
      ),
      mealPlan: row['meal_plan'] as String,
      workoutPlan: row['workout_plan'] as String?,
      annotatedImageBase64: row['annotated_image'] as String,
    );
  }
}

class AnalysisTranslationDto {
  final String visualObservations;
  final String mealPlan;
  final String workoutPlan;
  final String physiqueType;

  const AnalysisTranslationDto({
    required this.visualObservations,
    required this.mealPlan,
    required this.workoutPlan,
    required this.physiqueType,
  });

  factory AnalysisTranslationDto.fromJson(Map<String, dynamic> json) {
    return AnalysisTranslationDto(
      visualObservations: json['visual_observations'] as String,
      mealPlan: json['meal_plan'] as String,
      workoutPlan: json['workout_plan'] as String,
      physiqueType: json['physique_type'] as String,
    );
  }
}
