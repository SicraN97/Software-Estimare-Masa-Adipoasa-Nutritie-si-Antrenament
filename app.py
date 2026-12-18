import streamlit as st
import cv2
import numpy as np
from PIL import Image

from vision_engine import analyze_body
from nutrition_engine import calculate_macros, generate_meal_plan_ollama

st.set_page_config(page_title="AI Body Composition & Nutrition", layout="wide")
st.title("🧬 Estimarea Masei Adipoase (Pose Estimation) & Regim Personalizat")
st.markdown("Încarcă o fotografie frontală pentru analiza antropometrică și generarea automată a planului alimentar.")

with st.sidebar:
    st.header("1. Date Antropometrice")
    gender = st.selectbox("Sex", ["Masculin", "Feminin"])
    age = st.number_input("Vârstă (ani)", min_value=14, max_value=90, value=24)
    height_cm = st.number_input("Înălțime (cm)", min_value=120, max_value=230, value=178)
    weight_kg = st.number_input("Greutate (kg)", min_value=35.0, max_value=250.0, value=78.0, step=0.5)

    st.header("2. Obiectiv & Stil de viață")
    activity = st.selectbox("Nivel de activitate", [
        "Sedentar (birou, fără sport)",
        "Ușor activ (1-3 antrenamente/săpt)",
        "Moderat activ (3-5 antrenamente/săpt)",
        "Foarte activ (6-7 antrenamente/săpt)",
    ], index=2)
    goal = st.selectbox("Obiectiv", [
        "Slăbire (Deficit caloric)",
        "Menținere",
        "Masă musculară (Surplus caloric)",
    ])
    preferences = st.text_input(
        "Preferințe / Alergii alimentare",
        placeholder="ex: fără lactoză, vegetarian...",
    )

uploaded_file = st.file_uploader(
    "Încarcă o poză frontală (corp întreg, haine mulate)",
    type=["jpg", "jpeg", "png"],
)

if uploaded_file is not None:
    image = Image.open(uploaded_file)
    image_np = np.array(image.convert("RGB"))
    image_bgr = cv2.cvtColor(image_np, cv2.COLOR_RGB2BGR)

    if st.button("🚀 Analizează Corpul și Generează Dieta", type="primary"):
        with st.spinner("Se rulează YOLOv11 Pose & Segmentation..."):
            annotated_bgr, result = analyze_body(
                image_bgr, height_cm, weight_kg, gender, age
            )

        if annotated_bgr is None:
            st.error(result)
        else:
            col1, col2 = st.columns([1, 1.2])
            with col1:
                st.subheader("Analiză Pose Estimation & Segmentare")
                annotated_rgb = cv2.cvtColor(annotated_bgr, cv2.COLOR_BGR2RGB)
                st.image(
                    annotated_rgb,
                    caption="Puncte cheie & măsurători estimate",
                    use_container_width=True,
                )

            with col2:
                st.subheader("Rezultate Compoziție Corporală")
                m1, m2, m3 = st.columns(3)
                m1.metric("Masă Adipoasă (BFP)", f"{result['bfp']} %")
                m2.metric("Masă Grasă", f"{result['fat_mass_kg']} kg")
                m3.metric("Masă Slabă (LBM)", f"{result['lean_mass_kg']} kg")
                st.caption(
                    f"Estimare vizuală: {result['visual_bfp_estimate']}% | "
                    f"Estimare geometrică: {result['geometric_bfp']}%"
                )
                st.info(
                    f"**Tip fizic:** {result['physique_type']}  \n"
                    f"{result['visual_observations']}"
                )
                st.caption(
                    f"Circumferințe estimate: Talie: {result['waist_cm']} cm | "
                    f"Șolduri: {result['hip_cm']} cm | Gât: {result['neck_cm']} cm"
                )
                st.warning("Estimările vizuale sunt orientative și nu înlocuiesc o măsurare profesională.")

                st.divider()
                st.subheader("Necesar Caloric & Macronutrienți (Katch-McArdle)")
                macros = calculate_macros(
                    result["lean_mass_kg"],
                    activity,
                    goal,
                    result["physique_type"],
                    result["visual_observations"],
                )
                c1, c2, c3, c4 = st.columns(4)
                c1.metric("Calorii Țintă", f"{macros['target_calories']} kcal")
                c2.metric("Proteine", f"{macros['protein_g']} g")
                c3.metric("Carbohidrați", f"{macros['carbs_g']} g")
                c4.metric("Grăsimi", f"{macros['fats_g']} g")

                st.divider()
                st.subheader("🥗 Plan Alimentar Personalizat (Generat de Ollama)")
                with st.spinner("Ollama (llama3.1:8b) generează meniul tău..."):
                    meal_plan = generate_meal_plan_ollama(
                        macros,
                        preferences,
                        result["physique_type"],
                        result["visual_observations"],
                    )
                    st.markdown(meal_plan)
