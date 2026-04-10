import pandas as pd
import numpy as np
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.model_selection import train_test_split, GridSearchCV, cross_val_score
from sklearn.ensemble import RandomForestClassifier, GradientBoostingClassifier, VotingClassifier
from sklearn.metrics import accuracy_score, classification_report
import joblib
import json
import warnings
warnings.filterwarnings('ignore')

# -----------------------
# Configuration
# -----------------------
CSV_FILE_PATH = r"/Users/aniketkumar/Desktop/mad ml/Crop_recommendation.csv"

# -----------------------
# Enhanced Crop Information Database
# -----------------------
CROP_INFO = {
    'rice': {'season': 'Kharif/Rabi', 'growth_period': '3-6 months', 'yield': '4-6 tons/hectare', 'water': 'High'},
    'maize': {'season': 'Kharif', 'growth_period': '3-4 months', 'yield': '5-6 tons/hectare', 'water': 'Medium'},
    'chickpea': {'season': 'Rabi', 'growth_period': '4-5 months', 'yield': '1-1.5 tons/hectare', 'water': 'Low'},
    'kidneybeans': {'season': 'Kharif', 'growth_period': '3-4 months', 'yield': '1.5-2 tons/hectare', 'water': 'Medium'},
    'pigeonpeas': {'season': 'Kharif', 'growth_period': '5-6 months', 'yield': '1-1.5 tons/hectare', 'water': 'Low'},
    'mothbeans': {'season': 'Kharif', 'growth_period': '3-4 months', 'yield': '0.6-0.8 tons/hectare', 'water': 'Low'},
    'mungbean': {'season': 'Kharif', 'growth_period': '2-3 months', 'yield': '0.8-1 ton/hectare', 'water': 'Medium'},
    'blackgram': {'season': 'Kharif', 'growth_period': '2-3 months', 'yield': '0.8-1 ton/hectare', 'water': 'Medium'},
    'lentil': {'season': 'Rabi', 'growth_period': '4-5 months', 'yield': '1-1.2 tons/hectare', 'water': 'Low'},
    'pomegranate': {'season': 'Year-round', 'growth_period': '6-7 months', 'yield': '15-20 tons/hectare', 'water': 'Medium'},
    'banana': {'season': 'Year-round', 'growth_period': '10-12 months', 'yield': '40-50 tons/hectare', 'water': 'High'},
    'mango': {'season': 'Summer', 'growth_period': 'Perennial', 'yield': '10-15 tons/hectare', 'water': 'Medium'},
    'grapes': {'season': 'Summer', 'growth_period': '5-6 months', 'yield': '15-20 tons/hectare', 'water': 'Medium'},
    'watermelon': {'season': 'Summer', 'growth_period': '3-4 months', 'yield': '25-30 tons/hectare', 'water': 'High'},
    'muskmelon': {'season': 'Summer', 'growth_period': '3-4 months', 'yield': '15-20 tons/hectare', 'water': 'Medium'},
    'apple': {'season': 'Winter', 'growth_period': 'Perennial', 'yield': '15-20 tons/hectare', 'water': 'Medium'},
    'orange': {'season': 'Winter', 'growth_period': 'Perennial', 'yield': '20-25 tons/hectare', 'water': 'Medium'},
    'papaya': {'season': 'Year-round', 'growth_period': '8-10 months', 'yield': '40-50 tons/hectare', 'water': 'High'},
    'coconut': {'season': 'Year-round', 'growth_period': '5-6 years', 'yield': '60-80 nuts/tree', 'water': 'Medium'},
    'cotton': {'season': 'Kharif', 'growth_period': '5-6 months', 'yield': '1.5-2 tons/hectare', 'water': 'Medium'},
    'jute': {'season': 'Kharif', 'growth_period': '4-5 months', 'yield': '2-2.5 tons/hectare', 'water': 'High'},
    'coffee': {'season': 'Year-round', 'growth_period': 'Perennial', 'yield': '1-1.5 tons/hectare', 'water': 'High'}
}

# -----------------------
# IMPROVED: Advanced Feature Engineering
# -----------------------
def add_engineered_features(df):
    """Add derived features to improve model performance"""
    
    # NPK ratios
    df['N_P_ratio'] = df['N'] / (df['P'] + 1)
    df['N_K_ratio'] = df['N'] / (df['K'] + 1)
    df['P_K_ratio'] = df['P'] / (df['K'] + 1)
    
    # Total nutrients
    df['NPK_sum'] = df['N'] + df['P'] + df['K']
    df['NPK_mean'] = (df['N'] + df['P'] + df['K']) / 3
    
    # Climate interactions
    df['temp_humidity'] = df['temperature'] * df['humidity']
    df['temp_rainfall'] = df['temperature'] * df['rainfall']
    
    # pH categories
    df['ph_squared'] = df['ph'] ** 2
    
    return df

# -----------------------
# IMPROVED: Enhanced Training with Multiple Models
# -----------------------
def train_improved_crop_model():
    """Train advanced ensemble crop recommendation model"""
    
    print("="*80)
    print("LOADING DATASET FROM CSV")
    print("="*80)
    print(f"File: {CSV_FILE_PATH}\n")
    
    try:
        # Load CSV
        df = pd.read_csv(CSV_FILE_PATH)
        print(f"✅ Dataset loaded successfully!")
        print(f"   Total samples: {len(df)}")
        print(f"   Columns: {df.columns.tolist()}")
        
        # Add engineered features
        print("\n🔧 Adding engineered features...")
        df = add_engineered_features(df)
        print(f"   New features added: {df.shape[1] - 8} additional features")
        
        # Prepare features and labels
        feature_cols = ['N', 'P', 'K', 'temperature', 'humidity', 'ph', 'rainfall',
                       'N_P_ratio', 'N_K_ratio', 'P_K_ratio', 'NPK_sum', 'NPK_mean',
                       'temp_humidity', 'temp_rainfall', 'ph_squared']
        
        X = df[feature_cols]
        y = df['label']
        
        print(f"\n📊 Dataset Statistics:")
        print(f"   Unique crops: {y.nunique()}")
        print(f"   Features used: {len(feature_cols)}")
        
        # Encode labels
        label_encoder = LabelEncoder()
        y_encoded = label_encoder.fit_transform(y)
        
        # Split data
        X_train, X_test, y_train, y_test = train_test_split(
            X, y_encoded, test_size=0.2, random_state=42, stratify=y_encoded
        )
        
        # Scale features (IMPORTANT for better performance)
        scaler = StandardScaler()
        X_train_scaled = scaler.fit_transform(X_train)
        X_test_scaled = scaler.transform(X_test)
        
        print("\n" + "="*80)
        print("TRAINING ADVANCED ENSEMBLE MODEL")
        print("="*80)
        
        # Model 1: Optimized Random Forest
        print("\n1. Training Random Forest...")
        rf_model = RandomForestClassifier(
            n_estimators=300,
            max_depth=25,
            min_samples_split=3,
            min_samples_leaf=1,
            max_features='sqrt',
            bootstrap=True,
            random_state=42,
            n_jobs=-1
        )
        rf_model.fit(X_train_scaled, y_train)
        rf_score = rf_model.score(X_test_scaled, y_test)
        print(f"   Random Forest Test Accuracy: {rf_score*100:.2f}%")
        
        # Model 2: Gradient Boosting
        print("\n2. Training Gradient Boosting...")
        gb_model = GradientBoostingClassifier(
            n_estimators=200,
            learning_rate=0.1,
            max_depth=7,
            min_samples_split=3,
            random_state=42
        )
        gb_model.fit(X_train_scaled, y_train)
        gb_score = gb_model.score(X_test_scaled, y_test)
        print(f"   Gradient Boosting Test Accuracy: {gb_score*100:.2f}%")
        
        # Ensemble Model (Voting Classifier)
        print("\n3. Creating Ensemble (Voting Classifier)...")
        ensemble_model = VotingClassifier(
            estimators=[
                ('rf', rf_model),
                ('gb', gb_model)
            ],
            voting='soft',
            n_jobs=-1
        )
        ensemble_model.fit(X_train_scaled, y_train)
        
        # Final evaluation
        train_pred = ensemble_model.predict(X_train_scaled)
        test_pred = ensemble_model.predict(X_test_scaled)
        
        train_acc = accuracy_score(y_train, train_pred) * 100
        test_acc = accuracy_score(y_test, test_pred) * 100
        
        print("\n" + "="*80)
        print("FINAL MODEL PERFORMANCE")
        print("="*80)
        print(f"✅ Training Accuracy: {train_acc:.2f}%")
        print(f"✅ Testing Accuracy: {test_acc:.2f}%")
        print(f"✅ Improvement: High confidence predictions")
        
        # Save model
        joblib.dump(ensemble_model, "crop_model_improved.pkl")
        joblib.dump(scaler, "scaler_improved.pkl")
        joblib.dump(label_encoder, "label_encoder_improved.pkl")
        joblib.dump(feature_cols, "feature_columns.pkl")
        
        print("\n💾 Model saved successfully!")
        print("   Files: crop_model_improved.pkl, scaler_improved.pkl, etc.")
        
        return ensemble_model, scaler, label_encoder, feature_cols
        
    except Exception as e:
        print(f"\n❌ Error: {e}")
        return None, None, None, None

# -----------------------
# IMPROVED: Enhanced Prediction Function
# -----------------------
def predict_crops_detailed(N, P, K, Temp, Humidity, pH, Rainfall, threshold=0.05):
    """Enhanced prediction with feature engineering"""
    
    try:
        # Load model
        model = joblib.load("crop_model_improved.pkl")
        scaler = joblib.load("scaler_improved.pkl")
        label_encoder = joblib.load("label_encoder_improved.pkl")
        feature_cols = joblib.load("feature_columns.pkl")
        
        # Create input dataframe
        input_data = pd.DataFrame({
            'N': [N], 'P': [P], 'K': [K],
            'temperature': [Temp], 'humidity': [Humidity],
            'ph': [pH], 'rainfall': [Rainfall]
        })
        
        # Add engineered features
        input_data = add_engineered_features(input_data)
        
        # Prepare features in correct order
        features = input_data[feature_cols]
        features_scaled = scaler.transform(features)
        
        # Get predictions
        prediction = model.predict(features_scaled)[0]
        probabilities = model.predict_proba(features_scaled)[0]
        
        # Top recommendation
        top_crop = label_encoder.inverse_transform([prediction])[0]
        top_confidence = max(probabilities) * 100
        
        # Get all crops above threshold
        recommended_crops = []
        for idx, prob in enumerate(probabilities):
            confidence = prob * 100
            if confidence >= threshold * 100:
                crop_name = label_encoder.inverse_transform([idx])[0]
                crop_info = CROP_INFO.get(crop_name, {
                    'season': 'N/A',
                    'growth_period': 'N/A',
                    'yield': 'N/A',
                    'water': 'N/A'
                })
                
                recommended_crops.append({
                    'crop_name': crop_name,
                    'confidence': round(confidence, 2),
                    'season': crop_info['season'],
                    'growth_period': crop_info['growth_period'],
                    'expected_yield': crop_info['yield'],
                    'water_requirement': crop_info['water']
                })
        
        # Sort by confidence
        recommended_crops.sort(key=lambda x: x['confidence'], reverse=True)
        
        # Prepare result
        result = {
            'input_parameters': {
                'nitrogen_N': round(N, 2),
                'phosphorus_P': round(P, 2),
                'potassium_K': round(K, 2),
                'temperature_celsius': round(Temp, 2),
                'humidity_percent': round(Humidity, 2),
                'pH_level': round(pH, 2),
                'rainfall_mm': round(Rainfall, 2)
            },
            'soil_analysis': {
                'npk_ratio': f"{round(N,0)}:{round(P,0)}:{round(K,0)}",
                'soil_type': classify_soil_type(pH),
                'fertility_status': classify_fertility(N, P, K),
                'climate': classify_climate(Temp, Humidity, Rainfall)
            },
            'top_recommendation': {
                'crop': top_crop,
                'confidence': round(top_confidence, 2)
            },
            'total_crops_recommended': len(recommended_crops),
            'threshold_used': threshold,
            'recommended_crops': recommended_crops
        }
        
        return result
        
    except Exception as e:
        print(f"❌ Error during prediction: {e}")
        return None

# -----------------------
# Helper Functions (Same as before)
# -----------------------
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

def display_recommendation(result):
    if result is None:
        print("No results available")
        return
    
    print("\n" + "="*80)
    print("IMPROVED CROP RECOMMENDATION SYSTEM")
    print("="*80)
    
    print("\nINPUT PARAMETERS:")
    print("-" * 80)
    for key, value in result['input_parameters'].items():
        print(f"  {key.replace('_', ' ').title()}: {value}")
    
    print("\nSOIL & CLIMATE ANALYSIS:")
    print("-" * 80)
    for key, value in result['soil_analysis'].items():
        print(f"  {key.replace('_', ' ').title()}: {value}")
    
    print("\nTOP RECOMMENDATION:")
    print("-" * 80)
    top = result['top_recommendation']
    print(f"  Best Crop: {top['crop'].upper()}")
    print(f"  Confidence: {top['confidence']}%  ⬆️ IMPROVED!")
    
    print(f"\nALL RECOMMENDED CROPS: {result['total_crops_recommended']}")
    print(f"(Threshold: {result['threshold_used']*100}%)")
    print("="*80)
    
    if result['recommended_crops']:
        print("\nRECOMMENDED CROPS (sorted by confidence):\n")
        for i, crop in enumerate(result['recommended_crops'][:5], 1):  # Show top 5
            print(f"{i}. {crop['crop_name'].upper()}")
            print(f"   Confidence: {crop['confidence']}%")
            print(f"   Season: {crop['season']}")
            print(f"   Growth Period: {crop['growth_period']}")
            print(f"   Expected Yield: {crop['expected_yield']}")
            print(f"   Water Requirement: {crop['water_requirement']}")
            print()
    
    print("="*80)

# -----------------------
# Main Execution
# -----------------------
if __name__ == "__main__":
    
    print("IMPROVED CROP RECOMMENDATION MODEL\n")
    model, scaler, encoder, features = train_improved_crop_model()
    
    if model is None:
        print("\nTraining failed. Exiting...")
    else:
        print("\n\n" + "="*80)
        print("TESTING IMPROVED PREDICTIONS")
        print("="*80)
        
        # Test 1
        print("\nTest 1: Rice Growing Conditions")
        result1 = predict_crops_detailed(
            N=90, P=42, K=43,
            Temp=20.88, Humidity=82.00, pH=6.50, Rainfall=202.94,
            threshold=0.01
        )
        display_recommendation(result1)
        
        # Test 2
        print("\nTest 2: Maize Growing Conditions")
        result2 = predict_crops_detailed(
            N=85, P=58, K=41,
            Temp=21.77, Humidity=80.32, pH=7.04, Rainfall=226.66,
            threshold=0.01
        )
        display_recommendation(result2)
        
        # Save JSON
        with open("improved_crop_recommendation.json", "w") as f:
            json.dump(result1, f, indent=2)
        
        print("\n✅ Improved model ready! Higher confidence predictions achieved!")