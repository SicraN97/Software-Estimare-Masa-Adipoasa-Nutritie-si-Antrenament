import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/core/app_locale.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_record.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_repository.dart';
import 'package:mobile_app/features/body_analysis/ui/analysis_notifier.dart';
import 'package:mobile_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to Romanian and persists the selected language', () async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => AppLocale.language.value = 'ro');

    await AppLocale.initialize();
    expect(AppLocale.language.value, 'ro');

    expect(await AppLocale.setLanguage('en'), isTrue);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('app_language'), 'en');
  });

  test('resets unsupported saved languages to Romanian', () async {
    SharedPreferences.setMockInitialValues({'app_language': 'legacy'});

    await AppLocale.initialize();

    final preferences = await SharedPreferences.getInstance();
    expect(AppLocale.language.value, 'ro');
    expect(preferences.getString('app_language'), 'ro');
    expect(AppLocale.languageNames.keys, unorderedEquals(['ro', 'en']));
  });

  testWidgets('renders Romanian and English translations in LTR direction', (
    WidgetTester tester,
  ) async {
    addTearDown(() => AppLocale.language.value = 'ro');
    const appTitles = {'ro': 'Nouă analiză', 'en': 'New analysis'};

    for (final entry in appTitles.entries) {
      AppLocale.language.value = entry.key;
      await tester.pumpWidget(
        AppLocale(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (context) => Text(AppLocale.text(context, 'app_new')),
            ),
          ),
        ),
      );

      expect(find.text(entry.value), findsOneWidget);
      expect(
        tester
            .widget<Directionality>(find.byType(Directionality))
            .textDirection,
        TextDirection.ltr,
      );
    }
  });

  testWidgets('NutritionApp remains left-to-right for English', (
    WidgetTester tester,
  ) async {
    AppLocale.language.value = 'en';
    addTearDown(() => AppLocale.language.value = 'ro');

    SharedPreferences.setMockInitialValues({'app_language': 'en'});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analysisRepositoryProvider.overrideWithValue(
            _TestAnalysisRepository(),
          ),
        ],
        child: const NutritionApp(),
      ),
    );

    expect(
      Directionality.of(tester.element(find.byType(SplashScreen))),
      TextDirection.ltr,
    );
    final splashImage = tester.widget<Image>(find.byType(Image));
    expect(
      (splashImage.image as AssetImage).assetName,
      'assets/slate_oroboros.png',
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

class _TestAnalysisRepository implements AnalysisRepository {
  @override
  Future<void> initialize() async {}

  @override
  Future<AnalysisRecord> analyze({
    required String imagePath,
    required double heightCm,
    required double weightKg,
    required String gender,
    required int age,
    required String activity,
    required String goal,
    required String language,
  }) => throw UnimplementedError();

  @override
  Future<void> deleteAll() => throw UnimplementedError();

  @override
  Future<void> deleteRecord(String id) => throw UnimplementedError();

  @override
  Future<List<AnalysisRecord>> getHistory() async => [];
}
