
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

class ArrivedSafelyPage extends StatefulWidget {
  const ArrivedSafelyPage({super.key});

  @override
  State<ArrivedSafelyPage> createState() => _ArrivedSafelyPageState();
}

class _ArrivedSafelyPageState extends State<ArrivedSafelyPage> {
  bool isLoading = false;

  void finishJourney() {
    if (isLoading) return;

    setState(() => isLoading = true);

    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.arrivedBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 260,
                width: 260,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    height: 175,
                    width: 175,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.safeGreen,
                      size: 100,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 45),

              const Text(
                'Arrived safely',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              const Text(
                'You have successfully completed your safety journey. Thank you for using HerGuard.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.7,
                ),
              ),

              const SizedBox(height: 55),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isLoading ? null : finishJourney,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.safeGreen,
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: AppColors.safeGreen,
                  )
                      : const Text(
                    'Back to Home',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
