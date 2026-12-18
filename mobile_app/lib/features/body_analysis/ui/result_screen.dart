import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_locale.dart';
import '../data/analysis_api.dart';
import '../data/analysis_record.dart';
import 'analysis_notifier.dart';

class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(analysisNotifierProvider).latest;
    if (record == null) {
      return Center(child: Text(AppLocale.text(context, 'no_analysis')));
    }

    return _ResultContent(
      key: ValueKey(record.id),
      record: record,
      api: ref.watch(analysisApiProvider),
    );
  }
}

class _ResultContent extends StatefulWidget {
  final AnalysisRecord record;
  final AnalysisApi api;

  const _ResultContent({super.key, required this.record, required this.api});

  @override
  State<_ResultContent> createState() => _ResultContentState();
}

class _ResultContentState extends State<_ResultContent> {
  late String _visualObservations;
  late String _mealPlan;
  late String _physiqueType;
  String? _workoutPlan;
  String? _lastLanguage;
  bool _isTranslating = false;
  bool _translationUnavailable = false;
  int _translationRequest = 0;

  @override
  void initState() {
    super.initState();
    _visualObservations = widget.record.visualObservations;
    _mealPlan = widget.record.mealPlan;
    _physiqueType = widget.record.physiqueType;
    _workoutPlan = widget.record.workoutPlan;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = AppLocale.currentCode(context);
    if (_lastLanguage == null) {
      _lastLanguage = language;
    } else if (_lastLanguage != language) {
      _lastLanguage = language;
      _translateTo(language);
    }
  }

  void _translateTo(String language) {
    final request = ++_translationRequest;
    setState(() {
      _isTranslating = true;
      _translationUnavailable = false;
    });
    unawaited(_translate(language, request));
  }

  Future<void> _translate(String language, int request) async {
    try {
      final translated = await widget.api.translate(
        targetLanguage: language,
        visualObservations: widget.record.visualObservations,
        mealPlan: widget.record.mealPlan,
        workoutPlan: widget.record.workoutPlan?.trim() ?? '',
        physiqueType: widget.record.physiqueType,
      );
      if (!_isCurrentRequest(request, language)) return;
      setState(() {
        _visualObservations = translated.visualObservations;
        _mealPlan = translated.mealPlan;
        _physiqueType = translated.physiqueType;
        _workoutPlan = translated.workoutPlan;
        _isTranslating = false;
      });
    } on AnalysisApiException {
      if (!_isCurrentRequest(request, language)) return;
      setState(() {
        _visualObservations = widget.record.visualObservations;
        _mealPlan = widget.record.mealPlan;
        _physiqueType = widget.record.physiqueType;
        _workoutPlan = widget.record.workoutPlan;
        _isTranslating = false;
        _translationUnavailable = true;
      });
    }
  }

  bool _isCurrentRequest(int request, String language) {
    return mounted &&
        request == _translationRequest &&
        AppLocale.language.value == language;
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final imageBytes = base64Decode(record.annotatedImageBase64);
    final workoutPlan = _workoutPlan?.trim();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            imageBytes,
            semanticLabel: AppLocale.text(context, 'annotated_image_semantics'),
            fit: BoxFit.contain,
          ),
        ),
        if (_isTranslating || _translationUnavailable) ...[
          const SizedBox(height: 12),
          _translationStatus(context),
        ],
        const SizedBox(height: 16),
        Text(
          AppLocale.text(context, 'body_composition'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetricCard(
              AppLocale.text(context, 'bfp'),
              '${record.bfp.toStringAsFixed(1)} %',
            ),
            _MetricCard(
              AppLocale.text(context, 'fat_mass'),
              '${record.fatMassKg.toStringAsFixed(1)} kg',
            ),
            _MetricCard(
              AppLocale.text(context, 'lean_mass'),
              '${record.leanMassKg.toStringAsFixed(1)} kg',
            ),
            _MetricCard(
              AppLocale.text(context, 'waist'),
              '${record.waistCm.toStringAsFixed(1)} cm',
            ),
            _MetricCard(
              AppLocale.text(context, 'hip'),
              '${record.hipCm.toStringAsFixed(1)} cm',
            ),
            _MetricCard(
              AppLocale.text(context, 'neck'),
              '${record.neckCm.toStringAsFixed(1)} cm',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          AppLocale.text(context, 'visual_analysis'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocale.text(context, 'physique_type'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(AppLocale.physiqueName(context, _physiqueType)),
                const SizedBox(height: 12),
                Text(
                  AppLocale.text(context, 'visual_observations'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                _translationOverlay(SelectableText(_visualObservations)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          AppLocale.text(context, 'macros'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetricCard(
              AppLocale.text(context, 'calories'),
              '${record.macros['target_calories']} kcal',
            ),
            _MetricCard(
              AppLocale.text(context, 'protein'),
              '${record.macros['protein_g']} g',
            ),
            _MetricCard(
              AppLocale.text(context, 'carbohydrates'),
              '${record.macros['carbs_g']} g',
            ),
            _MetricCard(
              AppLocale.text(context, 'fats'),
              '${record.macros['fats_g']} g',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          AppLocale.text(context, 'meal_plan'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _translationOverlay(SelectableText(_mealPlan)),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.fitness_center),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                AppLocale.text(context, 'workout_plan'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _translationOverlay(
              SelectableText(
                workoutPlan == null || workoutPlan.isEmpty
                    ? AppLocale.text(context, 'workout_missing')
                    : workoutPlan,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _translationStatus(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(_isTranslating ? Icons.translate : Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                AppLocale.text(
                  context,
                  _isTranslating
                      ? 'translation_loading'
                      : 'translation_unavailable',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _translationOverlay(Widget child) {
    if (!_isTranslating) return child;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0.4, child: child),
        const Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;

  const _MetricCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Card(
        child: Semantics(
          label: '$label: $value',
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(label, textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
