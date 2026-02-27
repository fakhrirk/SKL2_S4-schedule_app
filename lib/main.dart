import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:get/get.dart';
import 'package:lite_storage/lite_storage.dart';

import 'mediator/mediator.dart';
import 'profile/profile_controller.dart';
import 'utils/api_constants.dart';
import 'utils/app_translations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Storage
  await LiteStorage.init();
  
  // Initialize Firebase (Keep for future sync)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase Initialization Warning: $e');
  }

  // Initialize Gemini
  Gemini.init(apiKey: ApiConstants.geminiApiKey);

  _loadInitialTheme();
  runApp(_ScheduleApp());
}

void _loadInitialTheme() {
  final savedTheme = LiteStorage.read('theme_mode');
  if (savedTheme != null) {
    switch (savedTheme) {
      case 'light':
        ProfileController.themeMode.value = ThemeMode.light;
        break;
      case 'dark':
        ProfileController.themeMode.value = ThemeMode.dark;
        break;
      default:
        ProfileController.themeMode.value = ThemeMode.system;
    }
  }
}

class _ScheduleApp extends StatelessWidget {
  final Mediator mediator = Mediator();

  @override
  Widget build(BuildContext context) {
    Mediator.instance = mediator;
    return Obx(() {
      final lang = LiteStorage.read('language') as String? ?? 'English';
      final locale = lang == 'Bahasa Indonesia' ? const Locale('id', 'ID') : const Locale('en', 'US');
      
      return GetMaterialApp(
        title: Mediator.title,
        debugShowCheckedModeBanner: false,
        theme: _buildLightTheme(),
        darkTheme: _buildDarkTheme(),
        themeMode: ProfileController.themeMode.value,
        initialRoute: Mediator.initialRoute,
        getPages: Mediator.getPages,
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: const Locale('en', 'US'),
      );
    });
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF667EEA),
        brightness: Brightness.light,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF667EEA),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF67A8E5),
        brightness: Brightness.dark,
      ),
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: const Color(0xFF0D1117),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Color(0xFF161B22),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF67A8E5),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
