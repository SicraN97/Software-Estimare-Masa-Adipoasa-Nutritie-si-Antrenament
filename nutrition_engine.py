import requests

ACTIVITY_FACTORS = {
    "Sedentar (birou, fără sport)": 1.2,
    "Ușor activ (1-3 antrenamente/săpt)": 1.375,
    "Moderat activ (3-5 antrenamente/săpt)": 1.55,
    "Foarte activ (6-7 antrenamente/săpt)": 1.725,
}

_LANGUAGE_NAMES = {
    "ro": "Romanian",
    "en": "English",
    "Romanian": "Romanian",
    "English": "English",
}


def _normalized_language_name(language_name: str) -> str:
    return _LANGUAGE_NAMES.get(language_name, "Romanian")


def _language_guard(language_name: str) -> str:
    language_name = _normalized_language_name(language_name)
    return (
        f"CRITICAL: Respond ONLY in {language_name}. "
        "Do NOT mix Romanian or English words unless required for technical terms."
    )


def calculate_macros(
    lean_mass_kg: float,
    activity: str,
    goal: str,
    physique_type: str = "",
    visual_observations: str = "",
) -> dict:
    resting_calories = 370 + 21.6 * lean_mass_kg
    maintenance = resting_calories * ACTIVITY_FACTORS.get(activity, 1.55)

    if goal == "Slăbire (Deficit caloric)":
        target = maintenance - 400
    elif goal == "Masă musculară (Surplus caloric)":
        target = maintenance + 300
    else:
        target = maintenance

    target = round(max(target, 1200) / 10) * 10
    protein_g = round(lean_mass_kg * 2.2)
    fats_g = round(target * 0.25 / 9)
    carbs_g = round((target - protein_g * 4 - fats_g * 9) / 4)

    return {
        "target_calories": int(target),
        "protein_g": max(protein_g, 0),
        "carbs_g": max(carbs_g, 0),
        "fats_g": max(fats_g, 0),
        "physique_type": physique_type,
        "visual_observations": visual_observations,
    }


def generate_meal_plan_ollama(
    macros: dict,
    preferences: str,
    physique_type: str = "",
    visual_observations: str = "",
    language_name: str = "Romanian",
) -> str:
    language_name = _normalized_language_name(language_name)
    language_rule = _language_guard(language_name)
    meal_structure = (
        "Creează un plan alimentar practic pentru o zi, cu cinci mese, în această "
        "ordine și cu aceste etichete exacte: „Mic dejun”, „Gustare”, „Prânz”, "
        "„Gustare”, „Cină”. Nu folosi „Breakfast”, „Lunch”, „Dinner” sau „Snack” "
        "și nu folosi „Apus” pentru cină. Oferă porții estimate și valori "
        "nutriționale aproximative pentru fiecare masă. "
        if language_name == "Romanian"
        else (
            "Create a practical one-day meal plan with five meals: breakfast, "
            "snack, lunch, snack, and dinner. Give estimated portions and "
            "approximate nutrition values for each meal. "
        )
    )
    prompt = (
        f"{language_rule}\n\n"
        f"{meal_structure}"
        f"Daily targets: {macros['target_calories']} kcal, "
        f"{macros['protein_g']} g protein, "
        f"{macros['carbs_g']} g carbohydrates, and "
        f"{macros['fats_g']} g fat. "
        f"Preferences or allergies: {preferences or 'none specified'}. "
        f"{f'Estimated physique type: {physique_type}. ' if physique_type else ''}"
        f"{f'Visual observations: {visual_observations} ' if visual_observations else ''}"
        f"\n\n{language_rule}"
    )
    try:
        response = requests.post(
            "http://localhost:11434/api/chat",
            json={
                "model": "qwen2.5vl:7b",
                "messages": [{"role": "user", "content": prompt}],
                "stream": False,
                "keep_alive": "5m",
                "options": {"num_predict": 700, "temperature": 0.4},
            },
            timeout=180,
        )
        if response.status_code != 200:
            print(response.text)
        response.raise_for_status()
        return (
            response.json()
            .get("message", {})
            .get("content", "Ollama nu a returnat un răspuns.")
        )
    except requests.RequestException as exc:
        return (
            "⚠️ Planul alimentar nu a putut fi generat. "
            "Verifică că Ollama este pornit și că modelul "
            "`qwen2.5vl:7b` este instalat "
            "(comandă: `ollama run qwen2.5vl:7b`).\n\n"
            f"Detalii: {exc}"
        )


def generate_workout_plan(
    physique_type: str,
    bfp: float,
    lean_mass_kg: float,
    goal: str,
    activity_level: str,
    sex: str,
    age: int,
    language_name: str = "Romanian",
) -> str:
    language_rule = _language_guard(language_name)
    prompt = (
        f"{language_rule}\n\n"
        "Create a personalized, realistic, structured workout plan using these "
        "details without making medical diagnoses: "
        f"physique type: {physique_type}; body-fat percentage (BFP): {bfp}%; "
        f"lean mass: {lean_mass_kg} kg; goal: {goal}; activity level: "
        f"{activity_level}; sex: {sex}; age: {age}. "
        "Include weekly frequency and recommended training days; identify the "
        "strength, hypertrophy, and cardio training types and session duration; "
        "list concrete exercises for each session with sets and repetitions; "
        "include warm-up, suitable progression, and recovery recommendations. "
        "Finish with a short disclaimer that the plan is for guidance only and "
        "should be adapted to individual ability. "
        f"\n\n{language_rule}"
    )
    try:
        response = requests.post(
            "http://localhost:11434/api/chat",
            json={
                "model": "qwen2.5vl:7b",
                "messages": [{"role": "user", "content": prompt}],
                "stream": False,
                "keep_alive": "5m",
                "options": {"num_predict": 700, "temperature": 0.4},
            },
            timeout=180,
        )
        if response.status_code != 200:
            print(response.text)
        response.raise_for_status()
        return (
            response.json()
            .get("message", {})
            .get("content", "Ollama nu a returnat un răspuns.")
        )
    except requests.RequestException as exc:
        return (
            "Planul de antrenament nu a putut fi generat. Verifică dacă Ollama "
            "este pornit și modelul `qwen2.5vl:7b` este instalat.\n\n"
            f"Detalii: {exc}"
        )
