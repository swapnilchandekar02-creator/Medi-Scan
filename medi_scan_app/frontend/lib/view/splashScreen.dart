import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medi_scan/view/loginScreen.dart';
import 'package:medi_scan/view/homeScreen.dart';
import 'package:medi_scan/view/doctorDashboard.dart';
import 'package:medi_scan/view/pathologistDashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  final Color _darkBackground = const Color(0xFF0B101A);
  final Color _gradientStart = const Color(0xFFFF8C78);
  final Color _gradientEnd = const Color(0xFFD14887);

  @override
  void initState() {
    super.initState();
    // Initialize Animation
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    await Future.delayed(const Duration(seconds: 3));

    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool? isLoggedIn = prefs.getBool('isLoggedIn');
    int? userRole = prefs.getInt('userRole');

    if (mounted) {
      if (isLoggedIn == true && userRole != null) {
        Widget nextScreen;
        
        switch (userRole) {
          case 0: // User
            nextScreen = const HomeScreen();
            break;
          case 1: // Doctor
            nextScreen = const DoctorDashboard();
            break;
          case 2: // Pathologist
            nextScreen = const Pathologistdashboard();
            break;
          default:
            nextScreen = const HomeScreen();
        }

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => nextScreen),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkBackground,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [_darkBackground, Colors.black],
            radius: 1.5,
            center: Alignment.center,
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _opacityAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 150,
                  height: 150,
                ),
                const SizedBox(height: 30),
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [_gradientStart, _gradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: const Text(
                    'MEDI SCAN',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}