import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/app_locale.dart';
import 'analysis_notifier.dart';

class NewAnalysisScreen extends ConsumerStatefulWidget {
  const NewAnalysisScreen({super.key});

  @override
  ConsumerState<NewAnalysisScreen> createState() => _NewAnalysisScreenState();
}

class _NewAnalysisScreenState extends ConsumerState<NewAnalysisScreen> {
  final _height = TextEditingController(text: '178');
  final _weight = TextEditingController(text: '78');
  final _age = TextEditingController(text: '24');
  String _gender = 'Masculin';
  String _activity = 'Moderat activ (3-5 antrenamente/săpt)';
  String _goal = 'Menținere';
  String? _imagePath;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (image != null) setState(() => _imagePath = image.path);
  }

  Future<void> _submit() async {
    if (_imagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocale.text(context, 'select_image_first'))),
      );
      return;
    }
    final height = double.tryParse(_height.text);
    final weight = double.tryParse(_weight.text);
    final age = int.tryParse(_age.text);
    if (height == null || weight == null || age == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocale.text(context, 'invalid_values'))),
      );
      return;
    }

    await ref
        .read(analysisNotifierProvider)
        .analyze(
          imagePath: _imagePath!,
          heightCm: height,
          weightKg: weight,
          gender: _gender,
          age: age,
          activity: _activity,
          goal: _goal,
          language: AppLocale.language.value,
        );
    if (!mounted) return;
    final notifier = ref.read(analysisNotifierProvider);
    if (notifier.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(notifier.error!)));
    } else if (notifier.latest != null) {
      context.go('/result');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analysisNotifierProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          label: AppLocale.text(context, 'transparency_label'),
          child: Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${AppLocale.text(context, 'technologies')}: YOLOv11-Pose • Qwen2.5-VL (Ollama) • FastAPI • Flutter',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(AppLocale.text(context, 'ai_gdpr_notice')),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _height,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'height_cm'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _weight,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'weight_kg'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _age,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'age'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _gender,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'sex'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: 'Masculin',
              child: Text(AppLocale.text(context, 'male')),
            ),
            DropdownMenuItem(
              value: 'Feminin',
              child: Text(AppLocale.text(context, 'female')),
            ),
          ],
          onChanged: (value) => setState(() => _gender = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _activity,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'activity_level'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: 'Sedentar (birou, fără sport)',
              child: Text(AppLocale.text(context, 'activity_sedentary')),
            ),
            DropdownMenuItem(
              value: 'Ușor activ (1-3 antrenamente/săpt)',
              child: Text(AppLocale.text(context, 'activity_light')),
            ),
            DropdownMenuItem(
              value: 'Moderat activ (3-5 antrenamente/săpt)',
              child: Text(AppLocale.text(context, 'activity_moderate')),
            ),
            DropdownMenuItem(
              value: 'Foarte activ (6-7 antrenamente/săpt)',
              child: Text(AppLocale.text(context, 'activity_high')),
            ),
          ],
          onChanged: (value) => setState(() => _activity = value!),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _goal,
          decoration: InputDecoration(
            labelText: AppLocale.text(context, 'goal'),
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: 'Slăbire (Deficit caloric)',
              child: Text(AppLocale.text(context, 'goal_weight_loss')),
            ),
            DropdownMenuItem(
              value: 'Menținere',
              child: Text(AppLocale.text(context, 'goal_maintenance')),
            ),
            DropdownMenuItem(
              value: 'Masă musculară (Surplus caloric)',
              child: Text(AppLocale.text(context, 'goal_muscle_gain')),
            ),
          ],
          onChanged: (value) => setState(() => _goal = value!),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: AppLocale.text(context, 'take_photo_semantics'),
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: Text(AppLocale.text(context, 'camera')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                button: true,
                label: AppLocale.text(context, 'choose_gallery_semantics'),
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: Text(AppLocale.text(context, 'gallery')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_imagePath != null)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(AppLocale.text(context, 'image_selected')),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: state.isLoading ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          child: state.isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(AppLocale.text(context, 'analyze')),
        ),
      ],
    );
  }
}
