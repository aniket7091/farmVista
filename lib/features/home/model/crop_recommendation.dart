class CropRecommendation {
  final String crop;
  final double confidence;
  final String season;
  final String growthPeriod;
  final String expectedYield;
  final String waterRequirement;
  final String description;
  final List<String> requirements;

  CropRecommendation({
    required this.crop,
    required this.confidence,
    required this.season,
    required this.growthPeriod,
    required this.expectedYield,
    required this.waterRequirement,
    this.description = '',
    this.requirements = const [],
  });

  factory CropRecommendation.fromJson(Map<String, dynamic> json) {
    List<String> reqList = [];
    if (json['requirements'] != null) {
      if (json['requirements'] is List) {
        reqList = (json['requirements'] as List)
            .map((e) => e.toString())
            .toList();
      }
    }

    return CropRecommendation(
      crop: json['crop_name'] ?? json['crop'] ?? 'Unknown',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
      season: json['season'] ?? 'N/A',
      growthPeriod: json['growth_period'] ?? 'N/A',
      expectedYield: json['expected_yield'] ?? 'N/A',
      waterRequirement: json['water_requirement'] ?? 'N/A',
      description: json['description'] ?? '',
      requirements: reqList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'crop_name': crop,
      'confidence': confidence,
      'season': season,
      'growth_period': growthPeriod,
      'expected_yield': expectedYield,
      'water_requirement': waterRequirement,
      'description': description,
      'requirements': requirements,
    };
  }
}

class CropRecommendationRequest {
  final double n;
  final double p;
  final double k;
  final double temperature;
  final double humidity;
  final double ph;
  final double rainfall;
  final double threshold;

  CropRecommendationRequest({
    required this.n,
    required this.p,
    required this.k,
    required this.temperature,
    required this.humidity,
    required this.ph,
    required this.rainfall,
    this.threshold = 0.05,
  });

  // FIX: Use correct field names matching FastAPI
  Map<String, dynamic> toJson() {
    return {
      'N': n,
      'P': p,
      'K': k,
      'temperature': temperature,  // lowercase
      'humidity': humidity,        // lowercase
      'ph': ph,                    // lowercase
      'rainfall': rainfall,        // lowercase
      'threshold': threshold,
    };
  }

  @override
  String toString() {
    return 'CropRecommendationRequest(N: $n, P: $p, K: $k, temp: $temperature, humidity: $humidity, ph: $ph, rainfall: $rainfall)';
  }
}

class CropRecommendationResponse {
  final bool success;
  final String message;
  final Map<String, dynamic>? inputParameters;
  final Map<String, dynamic>? soilAnalysis;
  final TopRecommendation? topRecommendation;
  final int totalCropsRecommended;
  final List<CropRecommendation> recommendations;

  CropRecommendationResponse({
    required this.success,
    required this.message,
    this.inputParameters,
    this.soilAnalysis,
    this.topRecommendation,
    this.totalCropsRecommended = 0,
    this.recommendations = const [],
  });

  factory CropRecommendationResponse.fromJson(Map<String, dynamic> json) {
    bool isSuccess = json['status'] == 'success';

    List<CropRecommendation> cropList = [];
    if (json['recommended_crops'] != null) {
      cropList = (json['recommended_crops'] as List)
          .map((crop) => CropRecommendation.fromJson(crop))
          .toList();
    }

    TopRecommendation? topRec;
    if (json['top_recommendation'] != null) {
      topRec = TopRecommendation.fromJson(json['top_recommendation']);
    }

    return CropRecommendationResponse(
      success: isSuccess,
      message: isSuccess ? 'Crops recommended successfully' : 'Failed',
      inputParameters: json['input_parameters'],
      soilAnalysis: json['soil_analysis'],
      topRecommendation: topRec,
      totalCropsRecommended: json['total_crops_recommended'] ?? 0,
      recommendations: cropList,
    );
  }
}

class TopRecommendation {
  final String crop;
  final double confidence;

  TopRecommendation({
    required this.crop,
    required this.confidence,
  });

  factory TopRecommendation.fromJson(Map<String, dynamic> json) {
    return TopRecommendation(
      crop: json['crop'] ?? '',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
    );
  }
}
