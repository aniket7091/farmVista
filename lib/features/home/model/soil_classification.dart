import 'package:flutter/foundation.dart';

class SoilClassificationRequest {
  final String color;
  final String texture;
  final String drainage;

  SoilClassificationRequest({
    required this.color,
    required this.texture,
    required this.drainage,
  });

  Map<String, dynamic> toJson() {
    return {
      'color': color,
      'texture': texture,
      'drainage': drainage,
    };
  }

  factory SoilClassificationRequest.fromJson(Map<String, dynamic> json) {
    return SoilClassificationRequest(
      color: json['color'] ?? '',
      texture: json['texture'] ?? '',
      drainage: json['drainage'] ?? '',
    );
  }
}

class SoilClassificationResponse {
  final bool success;
  final String message;
  final String? predictedSoilType;
  final List<String>? suitableCrops;

  SoilClassificationResponse({
    required this.success,
    required this.message,
    this.predictedSoilType,
    this.suitableCrops,
  });

  factory SoilClassificationResponse.fromJson(Map<String, dynamic> json) {
    debugPrint('Parsing JSON: $json'); // Debug print

    return SoilClassificationResponse(
      success: true, // Set to true since we got a response
      message: json['message'] ?? 'Soil classification successful',
      predictedSoilType: json['predicted_soil_type'],
      suitableCrops: json['recommended_crops'] != null
          ? List<String>.from(json['recommended_crops'])
          : null,
    );
  }
}