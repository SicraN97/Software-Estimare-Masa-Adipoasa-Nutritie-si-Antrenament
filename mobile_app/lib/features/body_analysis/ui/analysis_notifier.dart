import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/analysis_api.dart';
import '../data/analysis_record.dart';
import '../data/analysis_repository.dart';

final analysisApiProvider = Provider<AnalysisApi>(
  (ref) => AnalysisApi(),
);

final analysisRepositoryProvider = Provider<AnalysisRepository>(
  (ref) => LocalAnalysisRepository(api: ref.watch(analysisApiProvider)),
);

final analysisNotifierProvider = ChangeNotifierProvider<AnalysisNotifier>((
  ref,
) {
  final notifier = AnalysisNotifier(ref.watch(analysisRepositoryProvider));
  notifier.loadHistory();
  return notifier;
});

class AnalysisNotifier extends ChangeNotifier {
  final AnalysisRepository repository;

  AnalysisNotifier(this.repository);

  bool isLoading = false;
  String? error;
  AnalysisRecord? latest;
  List<AnalysisRecord> history = const [];

  Future<void> analyze({
    required String imagePath,
    required double heightCm,
    required double weightKg,
    required String gender,
    required int age,
    required String activity,
    required String goal,
    required String language,
  }) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      latest = await repository.analyze(
        imagePath: imagePath,
        heightCm: heightCm,
        weightKg: weightKg,
        gender: gender,
        age: age,
        activity: activity,
        goal: goal,
        language: language,
      );
      await loadHistory();
    } on AnalysisApiException catch (exception) {
      error = exception.message;
    } catch (_) {
      error = 'Analiza nu a putut fi procesată.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory() async {
    try {
      history = await repository.getHistory();
      notifyListeners();
    } catch (_) {
      error = 'Istoricul local nu poate fi încărcat.';
      notifyListeners();
    }
  }

  Future<void> deleteRecord(String id) async {
    await repository.deleteRecord(id);
    await loadHistory();
  }

  Future<void> deleteAll() async {
    await repository.deleteAll();
    await loadHistory();
  }

  void openRecord(AnalysisRecord record) {
    latest = record;
    notifyListeners();
  }
}
