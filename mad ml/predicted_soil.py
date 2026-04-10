import pandas as pd
import numpy as np 
from sklearn.tree import DecisionTreeClassifier
import joblib
import json
import warnings
warnings.filterwarnings('ignore')

# -----------------------
# Soil Data with Training
# -----------------------
soil_data = {
    'color': ['Black','Black','Red','Red','Brown','Brown','Brown','Red','Red','Black','Brown'],
    'texture': ['Sticky','Sticky','Gritty','Gritty','Smooth','Smooth','Gritty','Sticky','Smooth','Smooth','Sticky'],
    'drainage': ['Slow','Slow','Fast','Fast','Medium','Medium','Fast','Slow','Medium','Slow','Medium'],
    'soil_type': ['Black Soil','Black Soil','Red Sandy Soil','Red Sandy Soil','Loamy Soil','Loamy Soil',
                  'Sandy Loam','Red Clay','Laterite','Black Clay','Clay Loam']
}

# -----------------------
# Soil Type to Crop Mapping
# -----------------------
SOIL_CROP_DATABASE = {
    'Black Soil': {
        'suitable_crops': ['Cotton', 'Wheat', 'Jowar', 'Linseed', 'Virginia Tobacco', 'Castor', 'Sunflower'],
        'characteristics': 'Rich in calcium, potassium, and magnesium. Retains moisture well.',
        'pH_range': '7.2-8.5',
        'nitrogen_content': 'Medium to High',
        'best_season': 'Kharif and Rabi',
        'irrigation': 'Moderate - retains moisture',
        'fertilizer_need': 'Phosphorus supplementation recommended'
    },
    'Black Clay': {
        'suitable_crops': ['Rice', 'Cotton', 'Sugarcane', 'Wheat', 'Pulses'],
        'characteristics': 'High clay content, good water retention, fertile',
        'pH_range': '6.5-7.5',
        'nitrogen_content': 'High',
        'best_season': 'Kharif',
        'irrigation': 'Low to Moderate',
        'fertilizer_need': 'Balanced NPK'
    },
    'Red Sandy Soil': {
        'suitable_crops': ['Groundnut', 'Potato', 'Tomato', 'Millet', 'Pulses', 'Tobacco'],
        'characteristics': 'Light, porous, good drainage. Low in nutrients.',
        'pH_range': '5.5-6.5',
        'nitrogen_content': 'Low',
        'best_season': 'Kharif',
        'irrigation': 'High - poor water retention',
        'fertilizer_need': 'Organic matter and nitrogen essential'
    },
    'Red Clay': {
        'suitable_crops': ['Rice', 'Sugarcane', 'Wheat', 'Cotton', 'Oilseeds'],
        'characteristics': 'Moderate fertility, good water retention',
        'pH_range': '6.0-7.0',
        'nitrogen_content': 'Medium',
        'best_season': 'Kharif and Rabi',
        'irrigation': 'Moderate',
        'fertilizer_need': 'Phosphorus and potassium'
    },
    'Loamy Soil': {
        'suitable_crops': ['Wheat', 'Sugarcane', 'Cotton', 'Oilseeds', 'Vegetables', 'Fruits', 'Maize'],
        'characteristics': 'Best for cultivation. Balanced sand, silt, clay. High fertility.',
        'pH_range': '6.0-7.5',
        'nitrogen_content': 'High',
        'best_season': 'All seasons',
        'irrigation': 'Moderate',
        'fertilizer_need': 'Minimal - naturally fertile'
    },
    'Sandy Loam': {
        'suitable_crops': ['Carrot', 'Radish', 'Potato', 'Groundnut', 'Watermelon', 'Cucumber'],
        'characteristics': 'Good drainage, easy to work with, moderate fertility',
        'pH_range': '6.0-7.0',
        'nitrogen_content': 'Medium',
        'best_season': 'Rabi and Zaid',
        'irrigation': 'Frequent - drains quickly',
        'fertilizer_need': 'Regular organic matter'
    },
    'Laterite': {
        'suitable_crops': ['Cashew', 'Tea', 'Coffee', 'Rubber', 'Tapioca', 'Coconut'],
        'characteristics': 'Rich in iron and aluminum. Acidic. Poor in nitrogen and potash.',
        'pH_range': '4.5-6.0',
        'nitrogen_content': 'Very Low',
        'best_season': 'Monsoon crops',
        'irrigation': 'High',
        'fertilizer_need': 'Heavy nitrogen and organic manure'
    },
    'Clay Loam': {
        'suitable_crops': ['Wheat', 'Barley', 'Rice', 'Sugarcane', 'Cotton', 'Vegetables'],
        'characteristics': 'Good water holding capacity, fertile, sticky when wet',
        'pH_range': '6.5-7.5',
        'nitrogen_content': 'High',
        'best_season': 'Rabi',
        'irrigation': 'Moderate',
        'fertilizer_need': 'Balanced fertilization'
    }
}

CROP_DETAILS = {
    'Cotton': {'growth_period': '5-6 months', 'yield': '1500-2000 kg/hectare', 'market_value': 'High'},
    'Wheat': {'growth_period': '4-5 months', 'yield': '3000-4000 kg/hectare', 'market_value': 'High'},
    'Rice': {'growth_period': '3-6 months', 'yield': '4000-6000 kg/hectare', 'market_value': 'High'},
    'Sugarcane': {'growth_period': '12-18 months', 'yield': '60000-80000 kg/hectare', 'market_value': 'Very High'},
    'Groundnut': {'growth_period': '4-5 months', 'yield': '2000-3000 kg/hectare', 'market_value': 'Medium'},
    'Potato': {'growth_period': '3-4 months', 'yield': '20000-25000 kg/hectare', 'market_value': 'Medium'},
    'Tomato': {'growth_period': '3-4 months', 'yield': '25000-30000 kg/hectare', 'market_value': 'Medium'},
    'Maize': {'growth_period': '3-4 months', 'yield': '5000-6000 kg/hectare', 'market_value': 'Medium'},
    'Jowar': {'growth_period': '3-4 months', 'yield': '2000-3000 kg/hectare', 'market_value': 'Medium'},
    'Sunflower': {'growth_period': '3-4 months', 'yield': '1500-2000 kg/hectare', 'market_value': 'High'},
    'Tea': {'growth_period': 'Perennial', 'yield': '2000-2500 kg/hectare', 'market_value': 'Very High'},
    'Coffee': {'growth_period': 'Perennial', 'yield': '1000-1500 kg/hectare', 'market_value': 'Very High'},
    'Cashew': {'growth_period': 'Perennial', 'yield': '800-1000 kg/hectare', 'market_value': 'Very High'},
    'Carrot': {'growth_period': '3-4 months', 'yield': '20000-25000 kg/hectare', 'market_value': 'Medium'},
    'Radish': {'growth_period': '1-2 months', 'yield': '20000-25000 kg/hectare', 'market_value': 'Low'},
}

# -----------------------
# Train Model
# -----------------------
def train_soil_model():
    df = pd.DataFrame(soil_data)
    X = pd.get_dummies(df[['color','texture','drainage']])
    y = df['soil_type']
    
    model = DecisionTreeClassifier(max_depth=10, min_samples_split=2, random_state=42)
    model.fit(X, y)
    
    joblib.dump(model, "soil_model.pkl")
    joblib.dump(X.columns.tolist(), "soil_columns.pkl")
    
    print("Model trained successfully!")
    return model, X.columns.tolist()

# -----------------------
# Predict Function
# -----------------------
def predict_soil_and_crops(color, texture, drainage):
    """Main prediction function - returns complete results"""
    
    try:
        # Load model
        model = joblib.load("soil_model.pkl")
        cols = joblib.load("soil_columns.pkl")
    except:
        print("Model files not found. Training new model...")
        model, cols = train_soil_model()
    
    # Prepare input
    inp = pd.DataFrame([[color, texture, drainage]], columns=['color','texture','drainage'])
    inp_encoded = pd.get_dummies(inp).reindex(columns=cols, fill_value=0)
    
    # Predict
    predicted_soil = model.predict(inp_encoded)[0]
    confidence = max(model.predict_proba(inp_encoded)[0]) * 100
    
    # Get crop info
    soil_info = SOIL_CROP_DATABASE.get(predicted_soil, {})
    crops = soil_info.get('suitable_crops', [])
    
    # Get top 3 crop details
    top_crops_details = []
    for crop in crops[:3]:
        details = CROP_DETAILS.get(crop, {'growth_period': 'N/A', 'yield': 'N/A', 'market_value': 'N/A'})
        top_crops_details.append({
            'name': crop,
            'growth_period': details['growth_period'],
            'yield': details['yield'],
            'market_value': details['market_value']
        })
    
    # Prepare result
    result = {
        'input': {
            'color': color,
            'texture': texture,
            'drainage': drainage
        },
        'prediction': {
            'soil_type': predicted_soil,
            'confidence': round(confidence, 2)
        },
        'soil_properties': {
            'pH_range': soil_info.get('pH_range', 'N/A'),
            'nitrogen_content': soil_info.get('nitrogen_content', 'N/A'),
            'characteristics': soil_info.get('characteristics', 'N/A')
        },
        'recommendations': {
            'suitable_crops': crops,
            'total_crops': len(crops),
            'best_season': soil_info.get('best_season', 'N/A'),
            'irrigation': soil_info.get('irrigation', 'N/A'),
            'fertilizer': soil_info.get('fertilizer_need', 'N/A')
        },
        'top_crops': top_crops_details
    }
    
    return result

# -----------------------
# Display Function
# -----------------------
def display_prediction(result):
    """Display results in readable format"""
    print("\n" + "="*70)
    print("SOIL CLASSIFICATION & CROP RECOMMENDATION")
    print("="*70)
    
    print("\nINPUT:")
    print(f"  Color: {result['input']['color']}")
    print(f"  Texture: {result['input']['texture']}")
    print(f"  Drainage: {result['input']['drainage']}")
    
    print("\nPREDICTION:")
    print(f"  Soil Type: {result['prediction']['soil_type']}")
    print(f"  Confidence: {result['prediction']['confidence']}%")
    
    print("\nSOIL PROPERTIES:")
    print(f"  pH Range: {result['soil_properties']['pH_range']}")
    print(f"  Nitrogen: {result['soil_properties']['nitrogen_content']}")
    print(f"  Characteristics: {result['soil_properties']['characteristics']}")
    
    print("\nSUITABLE CROPS:")
    for i, crop in enumerate(result['recommendations']['suitable_crops'], 1):
        print(f"  {i}. {crop}")
    
    print(f"\nAGRICULTURAL RECOMMENDATIONS:")
    print(f"  Best Season: {result['recommendations']['best_season']}")
    print(f"  Irrigation: {result['recommendations']['irrigation']}")
    print(f"  Fertilizer: {result['recommendations']['fertilizer']}")
    
    print("\nTOP 3 CROP DETAILS:")
    for i, crop in enumerate(result['top_crops'], 1):
        print(f"\n  {i}. {crop['name']}")
        print(f"     Growth Period: {crop['growth_period']}")
        print(f"     Expected Yield: {crop['yield']}")
        print(f"     Market Value: {crop['market_value']}")
    
    print("\n" + "="*70)

# -----------------------
# Main
# -----------------------
if __name__ == "__main__":
    # Train model first
    print("Training model...")
    train_soil_model()
    
    # Test predictions
    print("\n\nTEST 1: Black, Sticky, Slow")
    result1 = predict_soil_and_crops('Black', 'Sticky', 'Slow')
    display_prediction(result1)
    
    print("\n\nTEST 2: Red, Gritty, Fast")
    result2 = predict_soil_and_crops('Red', 'Gritty', 'Fast')
    display_prediction(result2)
    
    print("\n\nTEST 3: Brown, Smooth, Medium")
    result3 = predict_soil_and_crops('Brown', 'Smooth', 'Medium')
    display_prediction(result3)
    
    # Save JSON
    with open("soil_result.json", "w") as f:
        json.dump(result1, f, indent=2)
    
    print("\n\nJSON saved to soil_result.json")
