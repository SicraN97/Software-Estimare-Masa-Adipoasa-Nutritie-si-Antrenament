// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile_app/main.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_record.dart';
import 'package:mobile_app/features/body_analysis/data/analysis_repository.dart';
import 'package:mobile_app/features/body_analysis/ui/analysis_notifier.dart';

void main() {
  testWidgets('App shows splash then opens new analysis', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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

    final splashImage = tester.widget<Image>(find.byType(Image));
    expect(splashImage.image, isA<AssetImage>());
    expect(
      (splashImage.image as AssetImage).assetName,
      'assets/slate_oroboros.png',
    );
    expect(splashImage.fit, BoxFit.cover);

    await tester.pump(const Duration(milliseconds: 4999));
    expect(find.text('Nouă analiză'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Nouă analiză'), findsOneWidget);
    expect(
      find.text(
        'Tehnologii: YOLOv11-Pose • Qwen2.5-VL (Ollama) • FastAPI • Flutter',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'AI Act UE 2024/1689: această aplicație folosește YOLO și Ollama pentru estimări asistate.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'GDPR: imaginea este procesată pentru analiză și nu trebuie considerată un diagnostic;',
      ),
      findsOneWidget,
    );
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
