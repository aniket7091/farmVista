import 'package:flutter/foundation.dart';

class SellData {
  final String state;
  final String district;
  final String market;
  final String commodity;
  final String variety;
  final String grade;
  final String arrivalDate;
  final String minPrice;
  final String maxPrice;
  final String modalPrice;

  SellData({
    required this.state,
    required this.district,
    required this.market,
    required this.commodity,
    required this.variety,
    required this.grade,
    required this.arrivalDate,
    required this.minPrice,
    required this.maxPrice,
    required this.modalPrice,
  });

  factory SellData.fromJson(Map<String, dynamic> json) {
    return SellData(
      state: json['state']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
      commodity: json['commodity']?.toString() ?? '',
      variety: json['variety']?.toString() ?? '',
      grade: json['grade']?.toString() ?? '',
      arrivalDate: json['arrival_date']?.toString() ?? '',
      minPrice: json['min_price']?.toString() ?? '0',
      maxPrice: json['max_price']?.toString() ?? '0',
      modalPrice: json['modal_price']?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'state': state,
      'district': district,
      'market': market,
      'commodity': commodity,
      'variety': variety,
      'grade': grade,
      'arrival_date': arrivalDate,
      'min_price': minPrice,
      'max_price': maxPrice,
      'modal_price': modalPrice,
    };
  }

  // Helper getters
  String get cropName => commodity;
  String get marketName => market;
  String get contactInfo => '$district, $state';
  String get distance => ''; // Not available in govt API
  DateTime get createdAt => _parseDate(arrivalDate);

  DateTime _parseDate(String dateStr) {
    try {
      // Parse format: "06/11/2025" (DD/MM/YYYY)
      final parts = dateStr.split('/');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // year
          int.parse(parts[1]), // month
          int.parse(parts[0]), // day
        );
      }
    } catch (e) {
      debugPrint('Error parsing date: $e');
    }
    return DateTime.now();
  }

  // Price range string
  String get priceRange => '₹$minPrice - ₹$maxPrice';

  // Average price
  double get averagePrice {
    try {
      final min = double.parse(minPrice);
      final max = double.parse(maxPrice);
      return (min + max) / 2;
    } catch (e) {
      return 0;
    }
  }
}
