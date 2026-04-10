import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TranslationService extends ChangeNotifier {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  static const String _apiKey = "36146e9ab652cdf6012d";
  String _currentLanguage = 'en';
  bool _isInitialized = false;

  // ✅ Separate cache for each language
  final Map<String, Map<String, String>> _cache = {};

  String get currentLanguage => _currentLanguage;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    if (_isInitialized) return;

    int retryCount = 0;
    const maxRetries = 3;

    while (retryCount < maxRetries) {
      try {
        if (retryCount > 0) {
          await Future.delayed(Duration(milliseconds: 500 * retryCount));
        }

        final prefs = await SharedPreferences.getInstance();
        _currentLanguage = prefs.getString('languageCode') ?? 'en';
        _isInitialized = true;

        debugPrint('✅ TranslationService initialized with language: $_currentLanguage');
        notifyListeners();
        return;
      } catch (e) {
        retryCount++;
        debugPrint('❌ Attempt $retryCount failed: $e');

        if (retryCount >= maxRetries) {
          debugPrint('⚠️ Using default language (English)');
          _currentLanguage = 'en';
          _isInitialized = true;
          notifyListeners();
          return;
        }
      }
    }
  }

  Future<void> setLanguage(String languageCode) async {
    if (_currentLanguage == languageCode) return;

    debugPrint('🔄 Changing language from $_currentLanguage to $languageCode');

    _currentLanguage = languageCode;

    // ✅ OPTIMIZATION: Do NOT clear cache when switching languages
    // This allows instant switching back to previously used languages
    // _cache.clear(); 
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('languageCode', languageCode);
      debugPrint('💾 Language saved to preferences');
    } catch (e) {
      debugPrint('⚠️ Could not save language preference: $e');
    }

    // ✅ Notify all listeners to rebuild
    notifyListeners();
    debugPrint('📢 All widgets notified to rebuild');
  }

  Future<String> translate(String text) async {
    // Empty or whitespace only
    if (text.trim().isEmpty) return text;

    // English - return as is
    if (_currentLanguage == 'en') {
      return text;
    }

    // ✅ Check cache for current language only
    if (_cache[_currentLanguage]?.containsKey(text) ?? false) {
      return _cache[_currentLanguage]![text]!;
    }

    // Translate using API
    try {
      String targetLang = _getMyMemoryLanguageCode(_currentLanguage);
      final url = Uri.parse(
          "https://api.mymemory.translated.net/get?q=${Uri.encodeComponent(text)}&langpair=en-US|$targetLang&key=$_apiKey"
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String translatedText = data["responseData"]["translatedText"] ?? text;

        // ✅ Store in cache for current language
        _cache.putIfAbsent(_currentLanguage, () => {});
        _cache[_currentLanguage]![text] = translatedText;

        return translatedText;
      }
    } catch (e) {
      debugPrint('Translation error for "$text": $e');
    }

    return text;
  }

  String translateSync(String text) {
    if (_currentLanguage == 'en') return text;
    if (text.trim().isEmpty) return text;

    // ✅ Only return from current language cache
    if (_cache[_currentLanguage]?.containsKey(text) ?? false) {
      return _cache[_currentLanguage]![text]!;
    }

    return text;
  }

  String _getMyMemoryLanguageCode(String languageCode) {
    switch (languageCode) {
      case 'hi':
        return 'hi-IN';
      case 'kn':
        return 'kn-IN';
      case 'mr':
        return 'mr-IN'; // Marathi
      case 'ta':
        return 'ta-IN'; // Tamil
      case 'te':
        return 'te-IN'; // Telugu
      case 'ml':
        return 'ml-IN'; // Malayalam
      case 'pa':
        return 'pa-IN'; // Punjabi
      case 'gu':
        return 'gu-IN'; // Gujarati
      case 'bn':
        return 'bn-IN'; // Bengali
      default:
        return 'en-US';
    }
  }

  void clearCache() {
    _cache.clear();
    debugPrint('🗑️ All cache cleared');
    notifyListeners();
  }
}
