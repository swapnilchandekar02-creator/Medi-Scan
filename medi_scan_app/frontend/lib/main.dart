import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:medi_scan/view/splashScreen.dart';

Future<void> main() async {
  // Ensure Flutter engine is ready before calling native services like Firebase.
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Check if Firebase is already initialized to prevent the duplicate-app error.
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "FIREBASE_API",
          appId: "FIREBASE_APP_ID",
          messagingSenderId: "FIREBASE_SENDER_ID",
          projectId: "FIREBASE_PROJECTID",
        ),
      );
    } else {
      // If already initialized, we just reference the existing instance.
      Firebase.app(); 
    }
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
  }

  runApp(const MediScan());
}

class MediScan extends StatelessWidget {
  const MediScan({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediScan',
      theme: _buildAestheticTheme(),
      home: const SplashScreen(),
    );
  }

  // Centrally managing the dark slate and cyan theme used throughout the app.
  ThemeData _buildAestheticTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: const Color(0xFF0F141F),
      primaryColor: const Color(0xFF00C2FF),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF00C2FF), // Accent Cyan.
        secondary: Color(0xFF2563EB), // Primary Blue.
        surface: Color(0xFF1A2232), // Darker card background.
      ),
      // Styling text globally for high-contrast visibility on dark backgrounds.
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Colors.white70),
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}