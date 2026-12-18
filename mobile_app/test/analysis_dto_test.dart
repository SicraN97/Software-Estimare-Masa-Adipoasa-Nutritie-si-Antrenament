import 'package:flutter_test/flutter_test.dart';

import 'package:mobile_app/features/body_analysis/data/analysis_dto.dart';

void main() {
  test('reads translated result fields from API response', () {
    final translation = AnalysisTranslationDto.fromJson({
      'visual_observations': 'Observaciones traducidas',
      'meal_plan': 'Plan de comidas traducido',
      'workout_plan': 'Plan de entrenamiento traducido',
      'physique_type': 'Tipo de cuerpo traducido',
    });

    expect(translation.visualObservations, 'Observaciones traducidas');
    expect(translation.mealPlan, 'Plan de comidas traducido');
    expect(translation.workoutPlan, 'Plan de entrenamiento traducido');
    expect(translation.physiqueType, 'Tipo de cuerpo traducido');
  });

  test('reads workout plan from API response', () {
    final dto = AnalysisDto.fromJson({
      'annotated_image_base64': '',
      'bfp': 20.0,
      'fat_mass_kg': 15.0,
      'lean_mass_kg': 60.0,
      'waist_cm': 80.0,
      'hip_cm': 95.0,
      'neck_cm': 38.0,
      'physique_type': 'Normal',
      'visual_observations': '',
      'macros': <String, dynamic>{},
      'meal_plan': 'Plan alimentar',
      'workout_plan': 'Plan de antrenament',
    });

    expect(dto.workoutPlan, 'Plan de antrenament');
  });

  test('loads legacy database record without workout plan', () {
    final record = AnalysisDto.recordFromDatabase({
      'id': 'legacy',
      'created_at': '2025-01-01T00:00:00.000',
      'bfp': 20.0,
      'fat_mass_kg': 15.0,
      'lean_mass_kg': 60.0,
      'waist_cm': 80.0,
      'hip_cm': 95.0,
      'neck_cm': 38.0,
      'physique_type': 'Normal',
      'visual_observations': '',
      'macros_json': '{}',
      'meal_plan': 'Plan alimentar',
      'annotated_image': '',
    });

    expect(record.workoutPlan, isNull);
  });
}
