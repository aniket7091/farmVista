
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../model/soil_classification.dart';

class SoilClassificationApiService {
  static String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    } else {
      return 'http://127.0.0.1:8000';
    }
  }

  static Future<SoilClassificationResponse> classifySoil(
      SoilClassificationRequest request) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/classify-soil'),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode(request.toJson()),
      );

      debugPrint('Status code: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return SoilClassificationResponse.fromJson(data);
      } else {
        return SoilClassificationResponse(
          success: false,
          message: 'Failed to classify soil: ${response.statusCode}',
          predictedSoilType: 'Unknown',
          suitableCrops: [],
        );
      }
    } catch (e) {
      return SoilClassificationResponse(
        success: false,
        message: 'Error connecting to soil classification service: $e',
        predictedSoilType: 'Unknown',
        suitableCrops: [],
      );
    }
  }
}
