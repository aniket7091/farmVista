import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../model/sell_data.dart';

class SellApiService {
  // Government of India Data API
  static const String govApiUrl = 'https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070';
  static const String apiKey = '579b464db66ec23bdd000001094b164496ec496c52e4ca427fd398e6';

  /// Get market data from Government API
  static Future<List<SellData>> getMarketPrices({
    String? state,
    String? district,
    String? commodity,
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      // Build query parameters
      final Map<String, String> queryParams = {
        'api-key': apiKey,
        'format': 'json',
        'limit': limit.toString(),
        'offset': offset.toString(),
      };

      // Add filters
      Map<String, String> filters = {};
      if (state != null && state.isNotEmpty) {
        filters['state'] = state;
      }
      if (district != null && district.isNotEmpty) {
        filters['district'] = district;
      }
      if (commodity != null && commodity.isNotEmpty) {
        filters['commodity'] = commodity;
      }

      if (filters.isNotEmpty) {
        queryParams['filters'] = json.encode(filters);
      }

      final uri = Uri.parse(govApiUrl).replace(queryParameters: queryParams);

      debugPrint('🔄 Fetching from: $uri');

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      debugPrint('📊 Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> decoded = json.decode(response.body);
        final List<dynamic> records = decoded['records'] ?? [];

        debugPrint('✅ Found ${records.length} records');

        return records.map((record) => SellData.fromJson(record)).toList();
      } else {
        throw Exception('Failed to load market data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Error: $e');
      throw Exception('Error fetching market data: $e');
    }
  }

  /// Search markets with multiple filters
  static Future<List<SellData>> searchMarkets({
    String? state,
    String? district,
    String? cropName,
    String? pincode, // Not used in govt API
  }) async {
    try {
      debugPrint('🔍 Searching markets:');
      debugPrint('   State: $state');
      debugPrint('   District: $district');
      debugPrint('   Crop: $cropName');

      // Convert crop name to API commodity format
      String? commodity = _mapCropToCommodity(cropName);

      return await getMarketPrices(
        state: state,
        district: district,
        commodity: commodity,
        limit: 50,
      );
    } catch (e) {
      throw Exception('Error searching markets: $e');
    }
  }

  /// Get all available states
  static Future<List<String>> getAvailableStates() async {
    try {
      final uri = Uri.parse(govApiUrl).replace(queryParameters: {
        'api-key': apiKey,
        'format': 'json',
        'limit': '100',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final Map<String, dynamic> decoded = json.decode(response.body);
        final List<dynamic> records = decoded['records'] ?? [];

        // Extract unique states
        final Set<String> states = {};
        for (var record in records) {
          if (record['state'] != null) {
            states.add(record['state'].toString());
          }
        }

        return states.toList()..sort();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching states: $e');
      return [];
    }
  }

  /// Get districts for a state
  static Future<List<String>> getDistrictsForState(String state) async {
    try {
      final filters = {'state': state};
      final uri = Uri.parse(govApiUrl).replace(queryParameters: {
        'api-key': apiKey,
        'format': 'json',
        'filters': json.encode(filters),
        'limit': '100',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final Map<String, dynamic> decoded = json.decode(response.body);
        final List<dynamic> records = decoded['records'] ?? [];

        // Extract unique districts
        final Set<String> districts = {};
        for (var record in records) {
          if (record['district'] != null) {
            districts.add(record['district'].toString());
          }
        }

        return districts.toList()..sort();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching districts: $e');
      return [];
    }
  }

  /// Get available commodities
  static Future<List<String>> getAvailableCommodities() async {
    try {
      final uri = Uri.parse(govApiUrl).replace(queryParameters: {
        'api-key': apiKey,
        'format': 'json',
        'limit': '100',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final Map<String, dynamic> decoded = json.decode(response.body);
        final List<dynamic> records = decoded['records'] ?? [];

        // Extract unique commodities
        final Set<String> commodities = {};
        for (var record in records) {
          if (record['commodity'] != null) {
            commodities.add(record['commodity'].toString());
          }
        }

        return commodities.toList()..sort();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching commodities: $e');
      return [];
    }
  }

  /// Map common crop names to API commodity names
  static String? _mapCropToCommodity(String? cropName) {
    if (cropName == null) return null;

    final Map<String, String> cropMapping = {
      // Common mappings
      'chilli': 'Dry Chillies',
      'chillies': 'Dry Chillies',
      'green chilli': 'Green Chilli',
      'lemon': 'Lemon',
      'ladies finger': 'Bhindi(Ladies Finger)',
      'bhindi': 'Bhindi(Ladies Finger)',
      'okra': 'Bhindi(Ladies Finger)',
      'cauliflower': 'Cauliflower',
      'onion': 'Onion',
      'potato': 'Potato',
      'tomato': 'Tomato',
      'rice': 'Paddy(Dhan)(Common)',
      'wheat': 'Wheat',
      'maize': 'Maize',
      'groundnut': 'Groundnut',
      'cotton': 'Cotton',
      'sugarcane': 'Sugarcane',
      'turmeric': 'Turmeric',
      'ginger': 'Ginger(Green)',
      'garlic': 'Garlic',
      'carrot': 'Carrot',
      'cabbage': 'Cabbage',
      'brinjal': 'Brinjal',
      'cucumber': 'Cucumber',
      'bitter gourd': 'Bitter gourd',
    };

    // Case-insensitive lookup
    final lowerCropName = cropName.toLowerCase();
    for (var entry in cropMapping.entries) {
      if (lowerCropName.contains(entry.key)) {
        return entry.value;
      }
    }

    // Return original if no mapping found
    return cropName;
  }

  /// Health check for government API
  static Future<bool> checkHealth() async {
    try {
      final uri = Uri.parse(govApiUrl).replace(queryParameters: {
        'api-key': apiKey,
        'format': 'json',
        'limit': '1',
      });

      final response = await http.get(uri);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Legacy method for backward compatibility
  static Future<List<SellData>> getAllSellData() async {
    return await getMarketPrices(limit: 100);
  }

  /// Get sell data by filters (backward compatibility)
  static Future<List<SellData>> getSellDataByFilters({
    String? state,
    String? pincode,
    String? cropName,
    List<String>? districts,
    List<String>? crops,
    String? farmerPin,
    int? month,
    int topN = 3,
  }) async {
    return await searchMarkets(
      state: state,
      district: districts?.first,
      cropName: cropName ?? crops?.first,
    );
  }
}
