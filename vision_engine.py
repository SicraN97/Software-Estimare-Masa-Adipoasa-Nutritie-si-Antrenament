import base64
import json
import os
import re
from typing import Dict, Optional, Tuple
import requests

import cv2
import numpy as np
from ultralytics import YOLO

MODEL_NAME = os.getenv("POSE_MODEL", "yolo11n-pose.pt")
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://localhost:11434").rstrip("/")
VISION_MODEL = "qwen2.5vl:7b"
_LANGUAGE_NAMES = {
    "ro": "Romanian",
    "en": "English",
    "Romanian": "Romanian",
    "English": "English",
}
_model = None

_VISUAL_FALLBACKS = {
    "Romanian": (
        "Analiza vizuală Ollama nu este disponibilă; "
        "estimarea este bazată pe măsurătorile geometrice."
    ),
    "English": (
        "Ollama visual analysis is unavailable; the estimate is based on "
        "geometric measurements."
    ),
}

_PHYSIQUE_TYPE_FALLBACKS = {
    "Romanian": "Normal / Mediu",
    "English": "Normal / Average",
}

_PHYSIQUE_CATEGORIES = {
    "competition_bodybuilder",
    "athletic_lean",
    "average",
    "overweight",
    "obesity",
}


def analyze_visual_physique(
    image_bgr: np.ndarray,
    geometric_bfp: float,
    language_name: str = "Romanian",
) -> Dict:
    """Estimate physique with Ollama vision, with a geometric fallback."""
    language_name = _LANGUAGE_NAMES.get(language_name, "Romanian")
    fallback = {
        "visual_bfp_estimate": round(float(geometric_bfp), 1),
        "physique_category": "average",
        "physique_type": _PHYSIQUE_TYPE_FALLBACKS.get(
            language_name, _PHYSIQUE_TYPE_FALLBACKS["Romanian"]
        ),
        "visual_analysis_available": False,
        "visual_observations": _VISUAL_FALLBACKS.get(
            language_name, _VISUAL_FALLBACKS["Romanian"]
        ),
    }

    if image_bgr is None or image_bgr.size == 0:
        return fallback

    resized = image_bgr
    height, width = image_bgr.shape[:2]
    longest_side = max(height, width)
    if longest_side > 1024:
        scale = 1024.0 / longest_side
        resized = cv2.resize(
            image_bgr,
            (max(1, int(width * scale)), max(1, int(height * scale))),
            interpolation=cv2.INTER_AREA,
        )

    ok, encoded = cv2.imencode(".jpg", resized, [cv2.IMWRITE_JPEG_QUALITY, 85])
    if not ok:
        return fallback
    image_base64 = base64.b64encode(encoded.tobytes()).decode("ascii")

    language_rule = (
        f"CRITICAL: Respond ONLY in {language_name}. "
        "Do NOT mix Romanian or English words unless required for technical terms."
    )
    prompt = (
        f"{language_rule}\n\n"
        "Objectively assess the photo and estimate body-fat percentage (BFP) "
        "within a realistic range of 4% to 45%. Consider muscle definition, "
        "vascularity, abdominal and flank fat deposits, skin folds, and overall "
        "build; do not assume a low percentage. Use these reference categories: "
        "competition_bodybuilder (4%-8%), athletic_lean (9%-15%), average "
        "(16%-24%), overweight (25%-32%), obesity (33%-45%). "
        "Return only valid JSON with exactly these keys: "
        '{"visual_bfp_estimate": number, '
        '"physique_category": "competition_bodybuilder|athletic_lean|average|overweight|obesity", '
        '"physique_type": "short localized category label", '
        '"visual_observations": "short visual observation"}'
        f"Write physique_type and visual_observations in {language_name}; "
        "physique_category must be one of the listed technical codes. "
        f"\n\n{language_rule}"
    )

    def parse_result(payload: Dict) -> Optional[Dict]:
        if not isinstance(payload, dict):
            return None
        content = ""
        if isinstance(payload.get("message"), dict):
            content = payload["message"].get("content", "")
        if not content:
            content = payload.get("response", "")
        if not isinstance(content, str) or not content:
            return None

        match = re.search(r"\{[\s\S]*\}", content)
        if not match:
            return None
        try:
            parsed = json.loads(match.group(0))
        except json.JSONDecodeError:
            return None
        if not isinstance(parsed, dict):
            return None

        visual_bfp = parsed.get("visual_bfp_estimate")
        if (
            isinstance(visual_bfp, bool)
            or not isinstance(visual_bfp, (int, float))
            or not np.isfinite(visual_bfp)
            or not 4.0 <= visual_bfp <= 45.0
        ):
            return None

        physique_category = parsed.get("physique_category")
        physique_type = parsed.get("physique_type")
        observations = parsed.get("visual_observations")
        if (
            not isinstance(physique_category, str)
            or physique_category not in _PHYSIQUE_CATEGORIES
            or not isinstance(physique_type, str)
            or not physique_type.strip()
            or not isinstance(observations, str)
            or not observations.strip()
        ):
            return None

        return {
            "visual_bfp_estimate": round(float(visual_bfp), 1),
            "physique_category": physique_category,
            "physique_type": physique_type.strip(),
            "visual_analysis_available": True,
            "visual_observations": observations.strip(),
        }

    try:
        chat_response = requests.post(
            f"{OLLAMA_URL}/api/chat",
            json={
                "model": VISION_MODEL,
                "messages": [{
                    "role": "user",
                    "content": prompt,
                    "images": [image_base64],
                }],
                "stream": False,
                "format": "json",
                "keep_alive": "5m",
                "options": {"temperature": 0.1},
            },
            timeout=120,
        )
        if chat_response.status_code != 200:
            print(chat_response.text)
        chat_response.raise_for_status()
        parsed = parse_result(chat_response.json())
        if parsed is not None:
            return parsed
    except requests.RequestException:
        pass

    try:
        generate_response = requests.post(
            f"{OLLAMA_URL}/api/generate",
            json={
                "model": VISION_MODEL,
                "prompt": prompt,
                "images": [image_base64],
                "stream": False,
                "format": "json",
                "keep_alive": "5m",
                "options": {"temperature": 0.1},
            },
            timeout=120,
        )
        if generate_response.status_code != 200:
            print(generate_response.text)
        generate_response.raise_for_status()
        parsed = parse_result(generate_response.json())
        if parsed is not None:
            return parsed
    except requests.RequestException:
        pass

    return fallback


def _combine_bfp_estimates(geometric_bfp: float, visual: Dict) -> float:
    if not visual["visual_analysis_available"]:
        return float(np.clip(geometric_bfp, 3.0, 60.0))

    visual_bfp = float(visual["visual_bfp_estimate"])
    combined = 0.75 * visual_bfp + 0.25 * geometric_bfp
    is_very_defined = (
        visual["physique_category"]
        in {"competition_bodybuilder", "athletic_lean"}
        and visual_bfp < 14.0
    )
    final_bfp = (
        0.90 * visual_bfp + 0.10 * geometric_bfp
        if is_very_defined
        else combined
    )
    return float(np.clip(final_bfp, 3.0, 60.0))


def _get_model() -> YOLO:
    global _model
    if _model is None:
        _model = YOLO(MODEL_NAME)
    return _model


def _body_keypoints(result) -> np.ndarray:
    if result.keypoints is None or result.keypoints.xy is None:
        return np.empty((0, 3), dtype=np.float32)
    xy = result.keypoints.xy.cpu().numpy()
    conf = result.keypoints.conf.cpu().numpy() if result.keypoints.conf is not None else np.ones((*xy.shape[:2], 1))
    if len(xy) == 0:
        return np.empty((0, 3), dtype=np.float32)
    points = xy[0]
    confidence = conf[0] if conf.ndim == 2 else conf[0, :, 0]
    return np.column_stack((points, confidence))


def _point_at(points: np.ndarray, index: int, confidence: float = 0.25):
    if len(points) <= index:
        return None
    x, y, conf = points[index]
    return (int(x), int(y)) if conf >= confidence else None


def _horizontal_width(
    image: np.ndarray,
    center_y: float,
    half_height: int = 12,
    x_bounds: Optional[Tuple[float, float]] = None,
) -> float:
    height, width = image.shape[:2]
    y1 = max(0, int(center_y - half_height))
    y2 = min(height, int(center_y + half_height))
    x1 = max(0, int(x_bounds[0])) if x_bounds is not None else 0
    x2 = min(width, int(x_bounds[1])) if x_bounds is not None else width
    if y2 <= y1 or x2 <= x1:
        return 0.0
    gray = cv2.cvtColor(image[y1:y2, x1:x2], cv2.COLOR_BGR2GRAY)
    _, mask = cv2.threshold(cv2.GaussianBlur(gray, (5, 5), 0), 0, 255,
                             cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    cols = np.where(np.mean(mask, axis=0) > 8)[0]
    return float(cols[-1] - cols[0]) if len(cols) >= 2 else 0.0


def analyze_body(image_bgr: np.ndarray, height_cm: float, weight_kg: float,
                 gender: str, age: int,
                 language_name: str = "Romanian") -> Tuple[np.ndarray, Dict]:
    language_name = _LANGUAGE_NAMES.get(language_name, "Romanian")
    if image_bgr is None or image_bgr.size == 0:
        return None, "Imaginea introdusa nu este valida."

    try:
        predictions = _get_model()(image_bgr, verbose=False)
    except Exception as exc:
        return None, f"Nu s-a putut incarca/rula modelul YOLO Pose: {exc}"

    if not predictions or predictions[0].boxes is None or len(predictions[0].boxes) == 0:
        return None, "Nu a fost detectat un corp in fotografie. Incearca o poza cu corpul intreg."

    prediction = predictions[0]
    annotated = prediction.plot(labels=False, boxes=False)
    points = _body_keypoints(prediction)

    nose = _point_at(points, 0, 0.20)
    left_shoulder = _point_at(points, 5, 0.30)
    right_shoulder = _point_at(points, 6, 0.30)
    left_hip = _point_at(points, 11, 0.30)
    right_hip = _point_at(points, 12, 0.30)
    if any(point is None for point in (
        nose, left_shoulder, right_shoulder, left_hip, right_hip
    )):
        return None, "Corpul a fost detectat, dar punctele cheie sunt insuficiente. Foloseste o poza mai clara."

    shoulder_x = (left_shoulder[0] + right_shoulder[0]) / 2
    shoulder_y = (left_shoulder[1] + right_shoulder[1]) / 2
    hip_x = (left_hip[0] + right_hip[0]) / 2
    hip_y = (left_hip[1] + right_hip[1]) / 2
    if hip_y <= shoulder_y:
        return None, "Nu se poate masura trunchiul: pozitia umerilor si soldurilor este invalida."

    shoulder_width_px = abs(left_shoulder[0] - right_shoulder[0])
    if shoulder_width_px <= 0:
        return None, "Nu se poate masura trunchiul: latimea umerilor este invalida."

    ankles_visible = (
        len(points) > 16 and points[15, 2] > 0.5 and points[16, 2] > 0.5
    )
    if ankles_visible:
        ankle_y = (points[15, 1] + points[16, 1]) / 2
        body_height_px = max(abs(ankle_y - nose[1]), 1.0)
        px_to_cm = height_cm / body_height_px
    else:
        if left_shoulder is None or right_shoulder is None:
            return None, "Nu se poate calibra scara: umerii sau gleznele nu sunt vizibili suficient."
        torso_height_px = abs(hip_y - shoulder_y)
        if torso_height_px <= 0:
            return None, "Nu se poate calibra scara: distanta dintre umeri si solduri este invalida."
        torso_cm = height_cm * 0.30
        px_to_cm = torso_cm / torso_height_px
        body_height_px = height_cm / px_to_cm

    neck_y = nose[1] + (shoulder_y - nose[1]) * 0.35
    neck_half_width_px = shoulder_width_px * 0.21
    neck_x_bounds = (
        shoulder_x - neck_half_width_px,
        shoulder_x + neck_half_width_px,
    )
    neck_width_px = _horizontal_width(
        image_bgr, neck_y, x_bounds=neck_x_bounds
    )
    if neck_width_px <= 0:
        neck_width_px = max(shoulder_width_px * 0.22, 8)

    waist_y = shoulder_y + (hip_y - shoulder_y) * 0.68

    def torso_x_bounds_at(y: float) -> Tuple[float, float]:
        ratio = (y - shoulder_y) / (hip_y - shoulder_y)
        left_side_x = left_shoulder[0] + ratio * (left_hip[0] - left_shoulder[0])
        right_side_x = right_shoulder[0] + ratio * (right_hip[0] - right_shoulder[0])
        x_min = min(left_side_x, right_side_x)
        x_max = max(left_side_x, right_side_x)
        margin = (x_max - x_min) * 0.25
        return x_min - margin, x_max + margin

    waist_x_bounds = torso_x_bounds_at(waist_y)
    hip_x_bounds = torso_x_bounds_at(hip_y)
    waist_width_px = _horizontal_width(
        image_bgr, waist_y, x_bounds=waist_x_bounds
    )
    hip_width_px = _horizontal_width(
        image_bgr, hip_y, x_bounds=hip_x_bounds
    )

    def circumference(width_px: float, profile_factor: float) -> float:
        estimated_width_cm = max(width_px * px_to_cm, 1.0)
        return round(estimated_width_cm * profile_factor, 1)

    neck_cm = circumference(neck_width_px, 2.95)
    waist_cm = circumference(
        waist_width_px if waist_width_px > 0 else max(shoulder_width_px * 0.75, 1),
        2.55,
    )
    hip_cm = circumference(
        hip_width_px if hip_width_px > 0 else max(abs(left_hip[0] - right_hip[0]), 1),
        2.55,
    )

    height_in = height_cm / 2.54
    if gender == "Masculin":
        waist_neck_in = max((waist_cm - neck_cm) / 2.54, 1)
        navy_bfp = (
            86.010 * np.log10(waist_neck_in)
            - 70.041 * np.log10(height_in)
            + 36.76
        )
        rfm_bfp = 64 - 20 * (height_cm / waist_cm)
    else:
        waist_hip_neck_in = max((waist_cm + hip_cm - neck_cm) / 2.54, 1)
        navy_bfp = (
            163.205 * np.log10(waist_hip_neck_in)
            - 97.684 * np.log10(height_in)
            - 78.387
        )
        rfm_bfp = 76 - 20 * (height_cm / waist_cm)

    body_fat = 0.55 * navy_bfp + 0.45 * rfm_bfp
    geometric_bfp = float(np.clip(body_fat, 5.0, 60.0))

    visual = analyze_visual_physique(image_bgr, geometric_bfp, language_name)
    visual_bfp = float(visual["visual_bfp_estimate"])
    physique_type = visual["physique_type"]
    visual_observations = visual["visual_observations"]
    final_bfp = _combine_bfp_estimates(geometric_bfp, visual)
    bfp = final_bfp
    print(
        f"BFP analysis: geometric_bfp={geometric_bfp:.1f}, "
        f"visual_bfp_estimate={visual_bfp:.1f}, "
        f"physique_type={physique_type}, final_bfp={final_bfp:.1f}"
    )
    fat_mass_kg = round(weight_kg * bfp / 100.0, 1)
    lean_mass_kg = round(weight_kg - fat_mass_kg, 1)

    cv2.circle(annotated, (int(shoulder_x), int(shoulder_y)), 5, (255, 255, 0), -1)
    cv2.circle(annotated, (int(hip_x), int(hip_y)), 5, (0, 0, 255), -1)
    cv2.circle(annotated, (int(hip_x), int(waist_y)), 5, (0, 255, 255), -1)

    image_height, image_width = annotated.shape[:2]
    for y, x_bounds, color in (
        (neck_y, neck_x_bounds, (255, 255, 0)),
        (waist_y, waist_x_bounds, (0, 0, 255)),
        (hip_y, hip_x_bounds, (0, 255, 0)),
    ):
        line_y = int(round(y))
        line_x1 = max(0, int(x_bounds[0]))
        line_x2 = min(image_width - 1, int(x_bounds[1]))
        if 0 <= line_y < image_height and line_x2 > line_x1:
            cv2.line(annotated, (line_x1, line_y), (line_x2, line_y), color, 2)

    return annotated, {
        "bfp": round(bfp, 1),
        "geometric_bfp": round(geometric_bfp, 1),
        "visual_bfp_estimate": round(visual_bfp, 1),
        "physique_type": physique_type,
        "visual_observations": visual_observations,
        "fat_mass_kg": fat_mass_kg,
        "lean_mass_kg": lean_mass_kg,
        "waist_cm": waist_cm,
        "hip_cm": hip_cm,
        "neck_cm": neck_cm,
    }
