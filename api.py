import base64
import json
import os
import re
from typing import Optional

import cv2
import numpy as np
import requests
import uvicorn
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from nutrition_engine import (
    calculate_macros,
    generate_meal_plan_ollama,
    generate_workout_plan,
)
from vision_engine import analyze_body

app = FastAPI(title="AI Nutrition Body Analysis API")

LANGUAGE_NAMES = {
    "ro": "Romanian",
    "en": "English",
}
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://localhost:11434").rstrip("/")
OLLAMA_MODEL = "qwen2.5vl:7b"


class TranslationRequest(BaseModel):
    target_language: str
    visual_observations: str
    meal_plan: str
    workout_plan: str
    physique_type: str

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.post("/api/analyze")
async def analyze(
    file: UploadFile = File(...),
    height_cm: float = Form(...),
    weight_kg: float = Form(...),
    gender: str = Form(...),
    age: int = Form(...),
    activity: str = Form(...),
    goal: str = Form(...),
    language: str = Form("ro"),
):
    image_bytes: Optional[bytes] = None
    image_bgr: Optional[np.ndarray] = None
    annotated_bgr: Optional[np.ndarray] = None
    encoded_image: Optional[np.ndarray] = None

    try:
        language_name = LANGUAGE_NAMES.get(language, LANGUAGE_NAMES["ro"])

        if height_cm < 120 or height_cm > 230:
            raise HTTPException(status_code=422, detail="Înălțimea trebuie să fie între 120 și 230 cm.")
        if weight_kg < 35 or weight_kg > 250:
            raise HTTPException(status_code=422, detail="Greutatea trebuie să fie între 35 și 250 kg.")
        if age < 14 or age > 90:
            raise HTTPException(status_code=422, detail="Vârsta trebuie să fie între 14 și 90 ani.")

        image_bytes = await file.read()
        encoded = np.frombuffer(image_bytes, dtype=np.uint8)
        image_bgr = cv2.imdecode(encoded, cv2.IMREAD_COLOR)
        if image_bgr is None:
            raise HTTPException(status_code=400, detail="Fișierul încărcat nu este o imagine validă.")

        annotated_bgr, metrics = analyze_body(
            image_bgr, height_cm, weight_kg, gender, age, language_name
        )
        if annotated_bgr is None:
            raise HTTPException(status_code=422, detail=metrics)

        physique_type = metrics["physique_type"]
        visual_observations = metrics["visual_observations"]
        macros = calculate_macros(
            metrics["lean_mass_kg"],
            activity,
            goal,
            physique_type,
            visual_observations,
        )
        meal_plan = generate_meal_plan_ollama(
            macros,
            "",
            physique_type,
            visual_observations,
            language_name,
        )
        workout_plan = generate_workout_plan(
            physique_type,
            metrics["bfp"],
            metrics["lean_mass_kg"],
            goal,
            activity,
            gender,
            age,
            language_name,
        )

        ok, encoded_image = cv2.imencode(".jpg", annotated_bgr, [cv2.IMWRITE_JPEG_QUALITY, 85])
        if not ok:
            raise HTTPException(status_code=500, detail="Imaginea adnotată nu a putut fi encodată.")

        annotated_base64 = base64.b64encode(encoded_image.tobytes()).decode("ascii")
        return {
            "annotated_image_base64": annotated_base64,
            "bfp": metrics["bfp"],
            "geometric_bfp": metrics["geometric_bfp"],
            "visual_bfp_estimate": metrics["visual_bfp_estimate"],
            "physique_type": physique_type,
            "visual_observations": visual_observations,
            "fat_mass_kg": metrics["fat_mass_kg"],
            "lean_mass_kg": metrics["lean_mass_kg"],
            "waist_cm": metrics["waist_cm"],
            "hip_cm": metrics["hip_cm"],
            "neck_cm": metrics["neck_cm"],
            "macros": macros,
            "meal_plan": meal_plan,
            "workout_plan": workout_plan,
        }
    finally:
        await file.close()
        image_bytes = None
        image_bgr = None
        annotated_bgr = None
        encoded_image = None


@app.post("/api/translate")
async def translate(request: TranslationRequest):
    language_name = LANGUAGE_NAMES.get(
        request.target_language, LANGUAGE_NAMES["ro"]
    )

    source = {
        "visual_observations": request.visual_observations,
        "meal_plan": request.meal_plan,
        "workout_plan": request.workout_plan,
        "physique_type": request.physique_type,
    }
    language_rule = (
        f"CRITICAL: Respond ONLY in {language_name}. "
        "Do NOT mix Romanian or English words unless required for technical terms."
    )
    romanian_meal_names_rule = (
        "Pentru câmpul meal_plan, folosește exact denumirile „Mic dejun”, "
        "„Prânz”, „Cină” și „Gustare” (pentru fiecare gustare). Nu lăsa "
        "„Breakfast”, „Lunch”, „Dinner” sau „Snack” și nu folosi „Apus” pentru "
        "„Cină”. Păstrează ordinea meselor și toate gramajele.\n"
        if language_name == "Romanian"
        else ""
    )
    prompt = (
        f"{language_rule}\n\n"
        "Translate the values of all four JSON fields into the target language. "
        f"{romanian_meal_names_rule}"
        "Preserve all numbers, quantities, units, and the exact paragraph, "
        "line-break, bullet, and numbered-list structure. Keep the JSON keys "
        "exactly as provided and return only a valid JSON object with string values. "
        f"Target language: {language_name}.\n"
        f"Source JSON: {json.dumps(source, ensure_ascii=False)}\n\n"
        f"{language_rule}"
    )

    try:
        response = requests.post(
            f"{OLLAMA_URL}/api/chat",
            json={
                "model": OLLAMA_MODEL,
                "messages": [{"role": "user", "content": prompt}],
                "stream": False,
                "format": "json",
                "keep_alive": "5m",
                "options": {"temperature": 0.2},
            },
            timeout=120,
        )
        response.raise_for_status()
    except requests.RequestException as e:
        print("TRANSLATE BACKEND ERROR:", e)
        raise HTTPException(
            status_code=502,
            detail=f"The translation service is unavailable: {e}",
        ) from e

    try:
        response_payload = response.json()
        content = response_payload["message"]["content"]
        if not isinstance(content, str):
            raise TypeError("The translation response content must be text.")
        cleaned_content = re.sub(
            r"```(?:json)?",
            "",
            content,
            flags=re.IGNORECASE,
        ).strip()
        json_start = cleaned_content.find("{")
        json_end = cleaned_content.rfind("}")
        if json_start == -1 or json_end < json_start:
            raise ValueError("No JSON object found in the translation response.")
        translated = json.loads(cleaned_content[json_start : json_end + 1])

        if not isinstance(translated, dict):
            raise ValueError("The translation response must be a JSON object.")
        if set(translated) != set(source):
            raise ValueError(
                "The translation response must contain exactly the expected fields."
            )

        translated_fields = {}
        for field, original in source.items():
            value = translated.get(field)
            if not isinstance(value, str):
                raise TypeError(f"Translated field '{field}' must be text.")
            if not original:
                translated_fields[field] = ""
                continue
            original_numbers = [
                number.replace(",", ".")
                for number in re.findall(r"\d+(?:[.,]\d+)?", original)
            ]
            translated_numbers = [
                number.replace(",", ".")
                for number in re.findall(r"\d+(?:[.,]\d+)?", value)
            ]
            if original_numbers != translated_numbers:
                raise ValueError(
                    f"The translation service changed numeric values in '{field}'."
                )
            original_structure = (
                original.count("\n"),
                original.count("•"),
                len(re.findall(r"(?m)^\s*[-*]\s", original)),
                len(re.findall(r"(?m)^\s*\d+[.)]\s", original)),
            )
            translated_structure = (
                value.count("\n"),
                value.count("•"),
                len(re.findall(r"(?m)^\s*[-*]\s", value)),
                len(re.findall(r"(?m)^\s*\d+[.)]\s", value)),
            )
            if original_structure != translated_structure:
                raise ValueError(
                    f"The translation service changed text structure in '{field}'."
                )
            translated_fields[field] = value
    except (ValueError, KeyError, TypeError) as e:
        print("TRANSLATE BACKEND ERROR:", e)
        raise HTTPException(
            status_code=502,
            detail=f"The translation service returned an invalid response: {e}",
        ) from e

    return translated_fields


if __name__ == "__main__":
    uvicorn.run("api:app", host="0.0.0.0", port=8000)
