
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/services/firestore_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    navigateNext();
  }

  Future<void> navigateNext() async {
    // Display splash screen for 3 seconds.
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      // CASE 1: USER IS ALREADY LOGGED IN
      if (user != null) {
        bool isOfficer = false;

        try {
          isOfficer = await FirestoreService().isApprovedOfficer();
        } catch (e) {
          debugPrint('OFFICER CHECK ERROR: $e');
        }

        if (!mounted) return;

        if (isOfficer) {
          context.go('/officer-dashboard');
        } else {
          context.go('/home');
        }

        return;
      }

      // CASE 2: USER IS NOT LOGGED IN
      final prefs = await SharedPreferences.getInstance();

      final onboardingCompleted =
          prefs.getBool('onboarding_completed') ?? false;

      if (!mounted) return;

      if (onboardingCompleted) {
        context.go('/login');
      } else {
        context.go('/onboarding');
      }
    } catch (e) {
      debugPrint('SPLASH NAVIGATION ERROR: $e');

      if (!mounted) return;

      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.splashBackground,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 115,
                width: 115,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  size: 66,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                'HerGuard',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'SAFE. HEARD. PROTECTED.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 70),

              const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),

              const SizedBox(height: 16),

              const Text(
                'Mobile Computing Project',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
