import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../model/crop_recommendation.dart';

class CropRecommendationApiService {
  static String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    } else {
      return 'http://127.0.0.1:8000';
    }
  }

  static Future<CropRecommendationResponse> getCropRecommendations(
      CropRecommendationRequest request) async {
    try {
      debugPrint('📤 Sending request to: $baseUrl/recommend-crops');
      debugPrint('📤 Request body: ${json.encode(request.toJson())}');

      final response = await http.post(
        Uri.parse('$baseUrl/recommend-crops'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode(request.toJson()),
      );

      debugPrint('Status: ${response.statusCode}');
      debugPrint('Response: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return CropRecommendationResponse.fromJson(jsonData);
      } else {
        return CropRecommendationResponse(
          success: false,
          message: 'Error ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('Error: $e');
      return CropRecommendationResponse(
        success: false,
        message: 'Connection Error: Please ensure the server is running. ($e)',
      );
    }
  }

  static Future<bool> checkHealth() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/health'));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
