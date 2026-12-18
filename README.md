# Arhitectură software pentru estimarea maselor adipoase prin tehnici de Pose Estimation și personalizarea regimului alimentar și de antrenament

Proiect de licență — **Universitatea Internațională Danubius**, Facultatea de Media, Design și Tehnologie, Programul de studii: Informatică.

* **Student:** Andrei-Narcis Slate
* **Coordonator științific:** Conf. dr. Florin Postolache

## Descriere
Aplicație mobilă Android (**Flutter**) conectată la un backend local (**FastAPI** + **Ollama**), proiectată pe principiul *Privacy by Design* (procesare 100% locală, fără transfer de fotografii în cloud). Sistemul combină detecția geometrică a reperelor anatomice (**YOLOv11-Pose**) cu evaluarea vizuală semantică realizată de un model multimodal (**Qwen2.5-VL 7B**) pentru:
* estimarea procentului de grăsime corporală (**BFP**), masei grase și masei slabe;
* calculul necesarului caloric (**Katch-McArdle**) și al macronutrienților;
* generarea unui **plan alimentar personalizat** (`Mic dejun`, `Prânz`, `Cină`, `Gustare`) și a unui **plan de antrenament săptămânal**;
* **suport bilingv live (`RO` / `EN`)** printr-un endpoint dedicat (`POST /api/translate`);
* salvarea locală a istoricului analizelor în **SQLite**.

## Tehnologii utilizate
* **Client mobil:** Flutter (Dart), SQLite, `SharedPreferences`
* **Backend API:** Python 3.12, FastAPI, Uvicorn, OpenCV, NumPy
* **Inteligență Artificială (local):** Ultralytics `YOLOv11n-Pose`, Ollama (`qwen2.5vl:7b`)

## Structura proiectului
```text
.
├── api.py                 # Backend FastAPI (/api/analyze, /api/translate)
├── vision_engine.py       # Detecție YOLOv11-Pose + evaluare vizuală Qwen2.5-VL
├── nutrition_engine.py    # Calcul Katch-McArdle + generare plan alimentar/antrenament
├── requirements.txt       # Dependențe Python
├── yolo11n-pose.pt        # Modelul YOLOv11-Pose
└── mobile_app/            # Aplicația mobilă Flutter (Android)
