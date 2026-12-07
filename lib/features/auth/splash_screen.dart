import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../auth_home_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';
import '../../services/auth_service.dart';
import '../../services/onboarding_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer(const Duration(seconds: 3), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;

    Widget destination;
    try {
      if (AuthService().currentUser != null) {
        destination = const AuthenticatedHomeScreen();
      } else {
        final hasCompleted = await OnboardingPreferences().hasCompleted();
        destination = hasCompleted
            ? const LoginScreen()
            : const OnboardingScreen();
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo cargar la bienvenida: $error')),
      );
      destination = const LoginScreen();
    }

    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color brand = AppColors.primario;

    return Scaffold(
      backgroundColor: brand,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 150,
                          height: 150,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.superficie,
                            borderRadius: BorderRadius.circular(35),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.sombra,
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'images/buho.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 30),
                        const Text(
                          'TutorUP',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: AppColors.superficie,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Aprende, Estudia, Mejora y Comparte',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.superficie,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 45),
                        const CircularProgressIndicator(
                          color: AppColors.superficie,
                          strokeWidth: 3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
