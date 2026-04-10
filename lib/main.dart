import 'package:farmvista/features/Screens/SplashScreen/splash_screen.dart';
import 'package:farmvista/features/service/translation_services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/Themes/appTheme.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized');

    await Future.delayed(const Duration(milliseconds: 500));

    final translationService = TranslationService();
    await translationService.initialize();
    debugPrint('TranslationService initialized');

  } catch (e) {
    debugPrint('Initialization error: $e');
    // App will continue with default settings
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FarmVista',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
