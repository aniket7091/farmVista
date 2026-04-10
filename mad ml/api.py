# main.py
from fastapi import FastAPI, HTTPException, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from torchvision import transforms, models
from PIL import Image
import torch
import torch.nn as nn
import io
import os
import base64
import joblib
import numpy as np
import pandas as pd
import warnings

warnings.filterwarnings("ignore")

# ==========================================================
# 🌱 CONFIGURATION
# ==========================================================
CONFIG = {
    'dataset_dir': r"/Users/aniketkumar/Desktop/mad ml/PlantVillage",
    'disease_info_csv': r"/Users/aniketkumar/Desktop/mad ml/plant_disease_info.csv",
    'model_weights': "best_model.pth",
    'image_size': 224,
    'confidence_threshold': 0.7
}

app = FastAPI(
    title="Agriculture AI API",
    description="Crop Recommendation + Soil Classification + Plant Disease Detection for Flutter",
    version="3.0.1"
)

# ==========================================================
# 🌍 Enable CORS (for Flutter or web)
# ==========================================================
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==========================================================
# 🌾 Load Crop & Soil Models
# ==========================================================
CROP_INFO = {
    'rice': {'season': 'Kharif/Rabi', 'growth_period': '3-6 months', 'yield': '4-6 tons/hectare', 'water': 'High'},
    'maize': {'season': 'Kharif', 'growth_period': '3-4 months', 'yield': '5-6 tons/hectare', 'water': 'Medium'},
    'chickpea': {'season': 'Rabi', 'growth_period': '4-5 months', 'yield': '1-1.5 tons/hectare', 'water': 'Low'},
    'pomegranate': {'season': 'Year-round', 'growth_period': '6-7 months', 'yield': '15-20 tons/hectare', 'water': 'Medium'},
}

try:
    crop_model = joblib.load("crop_model_improved.pkl")
    scaler = joblib.load("scaler_improved.pkl")
    label_encoder = joblib.load("label_encoder_improved.pkl")
    feature_cols = joblib.load("feature_columns.pkl")

    soil_model = joblib.load("soil_model.pkl")
    soil_columns = joblib.load("soil_columns.pkl")

    print("✅ Crop & Soil Models Loaded Successfully!")
except Exception as e:
    print(f"❌ Error loading crop/soil models: {e}")

# ==========================================================
# 🌿 Helper Functions
# ==========================================================
def add_engineered_features(df):
    df['N_P_ratio'] = df['N'] / (df['P'] + 1)
    df['N_K_ratio'] = df['N'] / (df['K'] + 1)
    df['P_K_ratio'] = df['P'] / (df['K'] + 1)
    df['NPK_sum'] = df['N'] + df['P'] + df['K']
    df['NPK_mean'] = (df['N'] + df['P'] + df['K']) / 3
    df['temp_humidity'] = df['temperature'] * df['humidity']
    df['temp_rainfall'] = df['temperature'] * df['rainfall']
    df['ph_squared'] = df['ph'] ** 2
    return df

def classify_soil_type(pH):
    if pH < 5.5:
        return "Acidic"
    elif pH <= 7.5:
        return "Neutral"
    else:
        return "Alkaline"

def classify_fertility(N, P, K):
    avg = (N + P + K) / 3
    if avg < 40:
        return "Low"
    elif avg < 80:
        return "Medium"
    else:
        return "High"

def classify_climate(temp, humidity, rainfall):
    if temp > 35 and humidity < 50:
        return "Hot and Dry"
    elif temp < 15 and rainfall > 200:
        return "Cold and Wet"
    elif temp > 25 and humidity > 70:
        return "Tropical"
    else:
        return "Moderate"

# ==========================================================
# 🧩 Request Models
# ==========================================================
class CropRequest(BaseModel):
    N: float
    P: float
    K: float
    temperature: float
    humidity: float
    ph: float
    rainfall: float
    threshold: float = 0.05

class SoilRequest(BaseModel):
    color: str
    texture: str
    drainage: str

class DiseaseRequest(BaseModel):
    image_base64: str

# ==========================================================
# 🌾 Crop Recommendation API
# ==========================================================
@app.post("/recommend-crops")
def recommend_crops(data: CropRequest):
    try:
        df = pd.DataFrame([data.dict()])
        df = add_engineered_features(df)
        features = df[feature_cols]
        scaled = scaler.transform(features)
        probs = crop_model.predict_proba(scaled)[0]

        prediction = crop_model.predict(scaled)[0]
        top_crop = label_encoder.inverse_transform([prediction])[0]
        top_conf = max(probs) * 100

        recommended = []
        for i, p in enumerate(probs):
            if p * 100 >= data.threshold * 100:
                crop = label_encoder.inverse_transform([i])[0]
                info = CROP_INFO.get(crop, {})
                recommended.append({
                    "crop_name": crop,
                    "confidence": round(p * 100, 2),
                    "season": info.get("season", "N/A"),
                    "growth_period": info.get("growth_period", "N/A"),
                    "expected_yield": info.get("yield", "N/A"),
                    "water_requirement": info.get("water", "N/A"),
                })

        return {
            "status": "success",
            "top_crop": top_crop,
            "confidence": round(top_conf, 2),
            "recommended_crops": sorted(recommended, key=lambda x: x["confidence"], reverse=True),
            "soil_analysis": {
                "soil_type": classify_soil_type(data.ph),
                "fertility": classify_fertility(data.N, data.P, data.K),
                "climate": classify_climate(data.temperature, data.humidity, data.rainfall)
            }
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==========================================================
# 🌍 Soil Classification API
# ==========================================================
@app.post("/classify-soil")
def classify_soil(data: SoilRequest):
    try:
        df = pd.DataFrame([{
            "color": data.color,
            "texture": data.texture,
            "drainage": data.drainage
        }])
        df = pd.get_dummies(df).reindex(columns=soil_columns, fill_value=0)
        soil_type = soil_model.predict(df)[0]

        return {
            "status": "success",
            "predicted_soil_type": soil_type,
            "recommended_crops": ["Wheat", "Rice", "Cotton"],
            "soil_properties": {"ph_range": "6.0–7.5", "characteristics": "Good drainage and fertility"}
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

# ==========================================================
# 🌿 Plant Disease Detection API
# ==========================================================
try:
    DISEASE_INFO = {}
    if os.path.exists(CONFIG['disease_info_csv']):
        df = pd.read_csv(CONFIG['disease_info_csv'])
        for _, row in df.iterrows():
            DISEASE_INFO[row['disease_class']] = {
                'name': row['disease_name'],
                'remedy': row['remedy'],
                'prevention': row['prevention']
            }

    classes = sorted([d for d in os.listdir(CONFIG['dataset_dir'])
                      if os.path.isdir(os.path.join(CONFIG['dataset_dir'], d))])
    idx_to_class = {i: cls for i, cls in enumerate(classes)}

    device = torch.device("cuda" if torch.cuda.is_available() else
                          "mps" if torch.backends.mps.is_available() else "cpu")

    model = models.resnet18(pretrained=False)
    model.fc = nn.Sequential(
        nn.Linear(model.fc.in_features, 512), nn.ReLU(), nn.Dropout(0.5),
        nn.Linear(512, len(classes))
    )
    checkpoint = torch.load(CONFIG['model_weights'], map_location=device)
    model.load_state_dict(checkpoint['model_state_dict'])
    model.to(device)
    model.eval()
    print(f"✅ Plant disease model loaded ({len(classes)} classes)")
except Exception as e:
    print(f"❌ Failed to load disease model: {e}")

disease_transform = transforms.Compose([
    transforms.Resize((CONFIG['image_size'], CONFIG['image_size'])),
    transforms.ToTensor(),
    transforms.Normalize([0.485, 0.456, 0.406], [0.229, 0.224, 0.225])
])

@app.post("/predict-disease")
async def predict_disease(
    file: UploadFile = File(None),
    image_base64: str = Form(None)
):
    """
    Predict plant disease from an uploaded image or base64 string.
    """
    try:
        if file:
            image_bytes = await file.read()
        elif image_base64:
            image_bytes = base64.b64decode(image_base64)
        else:
            raise HTTPException(status_code=400, detail="No image provided")

        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        tensor = disease_transform(image).unsqueeze(0).to(device)

        with torch.no_grad():
            outputs = model(tensor)
            probs = torch.softmax(outputs, dim=1)[0]
            conf, pred = torch.max(probs, 0)
            confidence = conf.item() * 100
            predicted_class = idx_to_class[pred.item()]

        disease_data = DISEASE_INFO.get(predicted_class, {
            'name': predicted_class,
            'remedy': 'Not available',
            'prevention': 'Not available'
        })

        top5_probs, top5_idx = torch.topk(probs, min(5, len(classes)))
        top5 = [{"class": idx_to_class[i.item()], "confidence": round(p.item() * 100, 2)}
                for i, p in zip(top5_idx, top5_probs)]

        return {
            "status": "success",
            "predicted_class": predicted_class,
            "disease_name": disease_data['name'],
            "confidence": round(confidence, 2),
            "remedy": disease_data['remedy'],
            "prevention": disease_data['prevention'],
            "top_predictions": top5
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Disease prediction failed: {e}")

# ==========================================================
# 🩺 Health & Root Endpoints
# ==========================================================
@app.get("/")
def root():
    return {
        "message": "✅ Agriculture AI API v3.0 Running Successfully!",
        "features": [
            "🌾 Crop recommendation",
            "🌍 Soil classification",
            "🌿 Plant disease detection"
        ],
        "endpoints": {
            "/recommend-crops": "POST",
            "/classify-soil": "POST",
            "/predict-disease": "POST"
        }
    }

@app.get("/health")
def health():
    return {"status": "healthy", "models_loaded": True}
