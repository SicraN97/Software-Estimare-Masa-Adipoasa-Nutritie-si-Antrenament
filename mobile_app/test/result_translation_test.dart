import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/app_locale.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_api.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_dto.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_record.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_repository.dart';
import 'package:mobile_app/features/body_analysis/ui/analysis_notifier.dart';
import 'package:mobile_app/features/body_analysis/ui/result_screen.dart';

void main() {
  testWidgets('translates generated text when the selected language changes', (
    WidgetTester tester,
  ) async {
    AppLocale.language.value = 'ro';
    addTearDown(() => AppLocale.language.value = 'ro');

    final translationCompleter = Completer<AnalysisTranslationDto>();
    final api = _FakeAnalysisApi(translationCompleter);
    final notifier = AnalysisNotifier(LocalAnalysisRepository(api: api))
      ..latest = _record();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analysisApiProvider.overrideWithValue(api),
          analysisNotifierProvider.overrideWith((ref) => notifier),
        ],
        child: MaterialApp(home: AppLocale(child: ResultScreen())),
      ),
    );

    expect(find.text('Observație originală'), findsOneWidget);

    AppLocale.language.value = 'en';
    await tester.pump();

    expect(api.targetLanguage, 'en');
    expect(api.visualObservations, 'Observație originală');
    expect(api.mealPlan, 'Plan alimentar original');
    expect(api.workoutPlan, 'Plan de antrenament original');
    expect(api.physiqueType, 'Normal / Mediu');
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    translationCompleter.complete(
      const AnalysisTranslationDto(
        visualObservations: 'Translated observation',
        mealPlan: 'Translated meal plan',
        workoutPlan: 'Translated workout plan',
        physiqueType: 'Translated physique type',
      ),
    );
    await tester.pump();

    expect(find.text('Translated observation'), findsOneWidget);
    expect(find.text('Translated physique type'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Translated meal plan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Translated meal plan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Translated workout plan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Translated workout plan'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('shows source text when the translation service is unavailable', (
    WidgetTester tester,
  ) async {
    AppLocale.language.value = 'ro';
    addTearDown(() => AppLocale.language.value = 'ro');

    final api = _FailingAnalysisApi();
    final notifier = AnalysisNotifier(LocalAnalysisRepository(api: api))
      ..latest = _record();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analysisApiProvider.overrideWithValue(api),
          analysisNotifierProvider.overrideWith((ref) => notifier),
        ],
        child: MaterialApp(home: AppLocale(child: ResultScreen())),
      ),
    );

    AppLocale.language.value = 'en';
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Observație originală'), findsOneWidget);
    expect(
      find.text('Translation is unavailable. Showing the original text.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

class _FakeAnalysisApi extends AnalysisApi {
  final Completer<AnalysisTranslationDto> translationCompleter;
  String? targetLanguage;
  String? visualObservations;
  String? mealPlan;
  String? workoutPlan;
  String? physiqueType;

  _FakeAnalysisApi(this.translationCompleter);

  @override
  Future<AnalysisTranslationDto> translate({
    required String targetLanguage,
    required String visualObservations,
    required String mealPlan,
    required String workoutPlan,
    required String physiqueType,
  }) {
    this.targetLanguage = targetLanguage;
    this.visualObservations = visualObservations;
    this.mealPlan = mealPlan;
    this.workoutPlan = workoutPlan;
    this.physiqueType = physiqueType;
    return translationCompleter.future;
  }
}

class _FailingAnalysisApi extends AnalysisApi {
  @override
  Future<AnalysisTranslationDto> translate({
    required String targetLanguage,
    required String visualObservations,
    required String mealPlan,
    required String workoutPlan,
    required String physiqueType,
  }) {
    throw const AnalysisApiException('Translation service is unavailable.');
  }
}

AnalysisRecord _record() {
  return AnalysisRecord(
    id: 'test-record',
    createdAt: DateTime(2025),
    bfp: 20,
    fatMassKg: 15,
    leanMassKg: 60,
    waistCm: 80,
    hipCm: 95,
    neckCm: 38,
    physiqueType: 'Normal / Mediu',
    visualObservations: 'Observație originală',
    macros: const {
      'target_calories': 1800,
      'protein_g': 120,
      'carbs_g': 180,
      'fats_g': 60,
    },
    mealPlan: 'Plan alimentar original',
    workoutPlan: 'Plan de antrenament original',
    annotatedImageBase64: 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jf5kAAAAASUVORK5CYII=',
  );
}
