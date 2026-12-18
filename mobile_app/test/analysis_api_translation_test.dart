import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_api.dart';

void main() {
  test('posts translation to configured API with all source fields', () async {
    late http.Request request;
    final client = MockClient((incomingRequest) async {
      request = incomingRequest;
      return http.Response(
        jsonEncode({
          'visual_observations': 'Translated observations',
          'meal_plan': 'Translated meal plan',
          'workout_plan': 'Translated workout plan',
          'physique_type': 'Translated physique type',
        }),
        200,
      );
    });
    final api = AnalysisApi(
      baseUrl: 'http://10.0.2.2:8000/',
      translationClient: client,
    );

    final result = await api.translate(
      targetLanguage: 'en',
      visualObservations: 'Observații',
      mealPlan: 'Plan alimentar',
      workoutPlan: 'Plan antrenament',
      physiqueType: 'Normal / Mediu',
    );

    expect(request.method, 'POST');
    expect(request.url, Uri.parse('http://10.0.2.2:8000/api/translate'));
    expect(jsonDecode(request.body), {
      'target_language': 'en',
      'visual_observations': 'Observații',
      'meal_plan': 'Plan alimentar',
      'workout_plan': 'Plan antrenament',
      'physique_type': 'Normal / Mediu',
    });
    expect(result.physiqueType, 'Translated physique type');
    expect(api.translationTimeout.inSeconds, greaterThanOrEqualTo(60));
  });
}
