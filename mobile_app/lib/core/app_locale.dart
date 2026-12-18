import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocale extends InheritedNotifier<ValueNotifier<String>> {
  AppLocale({super.key, required super.child}) : super(notifier: language);

  static const _preferenceKey = 'app_language';
  static const _defaultLanguage = 'ro';
  static const _languageCodes = ['ro', 'en'];

  static const languageNames = <String, String>{
    'ro': 'Română',
    'en': 'English',
  };

  static final ValueNotifier<String> language = ValueNotifier<String>(
    _defaultLanguage,
  );

  static const _translations = <String, List<String>>{
    'splash_author_intro': [
      'Aplicație realizată de',
      'Application created by',
    ],
    'splash_author_name': [
      'Andrei-Narcis SLATE',
      'Andrei-Narcis SLATE',
    ],
    'splash_university': [
      'Universitatea Internațională Danubius',
      'Danubius International University',
    ],
    'technologies': ['Tehnologii', 'Technologies'],
    'transparency_label': [
      'Transparență AI și protecția datelor personale',
      'AI transparency and personal data protection',
    ],
    'ai_gdpr_notice': [
      'AI Act UE 2024/1689: această aplicație folosește YOLO și Ollama pentru estimări asistate. GDPR: imaginea este procesată pentru analiză și nu trebuie considerată un diagnostic; rezultatele sunt orientative. Istoricul poate fi șters oricând de pe ecranul Istoric.',
      'EU AI Act 2024/1689: this app uses YOLO and Ollama for assisted estimates. GDPR: the image is processed for analysis and is not a diagnosis; results are for guidance only. History can be deleted at any time from the History screen.',
    ],
    'app_new': ['Nouă analiză', 'New analysis'],
    'app_result': ['Rezultat', 'Result'],
    'app_history': ['Istoric', 'History'],
    'backend_settings': ['Setări server backend', 'Backend server settings'],
    'nav_analysis': ['Analiză', 'Analysis'],
    'nav_result': ['Rezultat', 'Result'],
    'nav_history': ['Istoric', 'History'],
    'language_tooltip': ['Selectează limba', 'Select language'],
    'language_save_failed': [
      'Limba selectată nu a putut fi salvată.',
      'The selected language could not be saved.',
    ],
    'height_cm': ['Înălțime (cm)', 'Height (cm)'],
    'weight_kg': ['Greutate (kg)', 'Weight (kg)'],
    'age': ['Vârstă', 'Age'],
    'sex': ['Sex', 'Sex'],
    'male': ['Masculin', 'Male'],
    'female': ['Feminin', 'Female'],
    'activity_level': ['Nivel de activitate', 'Activity level'],
    'activity_sedentary': ['Sedentar', 'Sedentary'],
    'activity_light': ['Ușor activ', 'Lightly active'],
    'activity_moderate': ['Moderat activ', 'Moderately active'],
    'activity_high': ['Foarte activ', 'Very active'],
    'goal': ['Obiectiv', 'Goal'],
    'goal_weight_loss': ['Slăbire', 'Weight loss'],
    'goal_maintenance': ['Menținere', 'Maintenance'],
    'goal_muscle_gain': ['Masă musculară', 'Muscle gain'],
    'camera': ['Cameră', 'Camera'],
    'gallery': ['Galerie', 'Gallery'],
    'image_selected': ['Imagine selectată', 'Image selected'],
    'analyze': ['Analizează', 'Analyze'],
    'select_image_first': [
      'Selectează o imagine pentru analiză.',
      'Select an image to analyze.',
    ],
    'invalid_values': [
      'Verifică valorile introduse.',
      'Check the values you entered.',
    ],
    'take_photo_semantics': ['Fă o fotografie', 'Take a photo'],
    'choose_gallery_semantics': [
      'Alege o imagine din galerie',
      'Choose an image from the gallery',
    ],
    'no_analysis': [
      'Nu există încă o analiză. Revino la „Analiză nouă”.',
      'There is no analysis yet. Return to “New analysis”.',
    ],
    'annotated_image_semantics': [
      'Imagine adnotată cu puncte și măsurători YOLO',
      'Image annotated with YOLO points and measurements',
    ],
    'body_composition': ['Compoziție corporală', 'Body composition'],
    'bfp': ['BFP', 'BFP'],
    'fat_mass': ['Masă grasă', 'Fat mass'],
    'lean_mass': ['Masă slabă', 'Lean mass'],
    'waist': ['Talie', 'Waist'],
    'hip': ['Șold', 'Hip'],
    'neck': ['Gât', 'Neck'],
    'visual_analysis': ['Analiză vizuală AI', 'AI visual analysis'],
    'physique_type': ['Tip constituție', 'Physique type'],
    'physique_competition': [
      'Culturist / Competiție',
      'Bodybuilder / Competition',
    ],
    'physique_athletic': ['Atletic / Definit', 'Athletic / Lean'],
    'physique_normal': ['Normal / Mediu', 'Normal / Average'],
    'physique_overweight': ['Supraponderal', 'Overweight'],
    'physique_obesity': ['Obezitate', 'Obesity'],
    'visual_observations': ['Observații vizuale AI', 'AI visual observations'],
    'macros': ['Macronutrienți', 'Macronutrients'],
    'calories': ['Calorii', 'Calories'],
    'protein': ['Proteine', 'Protein'],
    'carbohydrates': ['Carbohidrați', 'Carbohydrates'],
    'fats': ['Grăsimi', 'Fats'],
    'meal_plan': ['Plan alimentar', 'Meal plan'],
    'translation_loading': [
      'Se traduc rezultatele...',
      'Translating results...',
    ],
    'translation_unavailable': [
      'Traducerea nu este disponibilă. Sunt afișate textele originale.',
      'Translation is unavailable. Showing the original text.',
    ],
    'workout_plan': [
      'Plan de antrenament personalizat',
      'Personalized workout plan',
    ],
    'workout_missing': [
      'Niciun plan de antrenament salvat pentru această analiză.',
      'No workout plan was saved for this analysis.',
    ],
    'history_empty': [
      'Nu există analize salvate local.',
      'There are no analyses saved locally.',
    ],
    'delete_saved_data_semantics': [
      'Șterge toate datele personale salvate',
      'Delete all saved personal data',
    ],
    'delete_all_data': ['Șterge toate datele', 'Delete all data'],
    'delete_gdpr_title': ['Ștergere date GDPR', 'Delete GDPR data'],
    'delete_gdpr_body': [
      'Tot istoricul analizelor și planurile alimentare și de antrenament locale vor fi șterse.',
      'All local analysis history, meal plans, and workout plans will be deleted.',
    ],
    'cancel': ['Anulează', 'Cancel'],
    'delete_all': ['Șterge tot', 'Delete all'],
    'history_record_semantics': [
      'Analiză din {date}, BFP {bfp} la sută',
      'Analysis from {date}, BFP {bfp} percent',
    ],
    'history_subtitle': [
      'Masă slabă: {leanMass} kg\n{date}',
      'Lean mass: {leanMass} kg\n{date}',
    ],
    'delete_this_analysis': ['Șterge această analiză', 'Delete this analysis'],
    'server_dialog_title': ['Server backend', 'Backend server'],
    'url_label': ['Adresa URL', 'URL address'],
    'url_load_error': [
      'Adresa salvată nu a putut fi încărcată.',
      'The saved address could not be loaded.',
    ],
    'url_invalid': [
      'Introdu o adresă URL validă, cu http:// sau https://.',
      'Enter a valid URL beginning with http:// or https://.',
    ],
    'url_save_error': [
      'Adresa serverului nu a putut fi salvată.',
      'The server address could not be saved.',
    ],
    'save': ['Salvează', 'Save'],
  };

  static Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    final savedLanguage = preferences.getString(_preferenceKey);
    if (!languageNames.containsKey(savedLanguage)) {
      final saved = await preferences.setString(
        _preferenceKey,
        _defaultLanguage,
      );
      if (!saved) {
        throw StateError('The default language could not be saved.');
      }
      language.value = _defaultLanguage;
      return;
    }
    language.value = savedLanguage!;
  }

  static Future<bool> setLanguage(String code) async {
    if (!languageNames.containsKey(code)) {
      throw ArgumentError.value(code, 'code', 'Unsupported language code.');
    }
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_preferenceKey, code);
    if (!saved) return false;
    language.value = code;
    return true;
  }

  static String currentCode(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocale>();
    final code = scope?.notifier?.value ?? language.value;
    return languageNames.containsKey(code) ? code : _defaultLanguage;
  }

  static String text(
    BuildContext context,
    String key, {
    Map<String, Object?> values = const {},
  }) {
    final code = currentCode(context);
    final languageIndex = _languageCodes.indexOf(code);
    final translations = _translations[key];
    if (translations == null) return key;

    var translated = translations[languageIndex < 0 ? 0 : languageIndex];
    for (final entry in values.entries) {
      translated = translated.replaceAll(
        '{${entry.key}}',
        entry.value.toString(),
      );
    }
    return translated;
  }

  static String physiqueName(BuildContext context, String physiqueType) {
    final key = switch (physiqueType) {
      'Culturist / Competiție' => 'physique_competition',
      'Atletic / Definit' => 'physique_athletic',
      'Normal / Mediu' => 'physique_normal',
      'Supraponderal' => 'physique_overweight',
      'Obezitate' => 'physique_obesity',
      _ => null,
    };
    return key == null ? physiqueType : text(context, key);
  }
}
