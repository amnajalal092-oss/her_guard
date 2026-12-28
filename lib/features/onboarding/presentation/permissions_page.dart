
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';

class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  bool isRequesting = false;
  bool isContinuing = false;

  Future<void> requestLocation() async {
    setState(() => isRequesting = true);

    try {
      final status = await Permission.locationWhenInUse.request();

      if (!mounted) return;

      if (status.isPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permission is disabled. You can enable it in Settings.',
            ),
          ),
        );
      } else if (status.isDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission was not granted.'),
          ),
        );
      } else if (status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission granted successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to request location permission.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isRequesting = false);
      }
    }
  }

  // COMPLETE FIRST-TIME ONBOARDING
  Future<void> continueToLogin() async {
    if (isContinuing) return;

    setState(() => isContinuing = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool('onboarding_completed', true);

      if (!mounted) return;

      context.go('/login');
    } catch (e) {
      if (!mounted) return;

      setState(() => isContinuing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save onboarding progress.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 25),

              const Text(
                'A few permissions',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'HerGuard needs certain permissions to provide its safety features.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: AppColors.textGrey,
                ),
              ),

              const SizedBox(height: 35),

              _permissionCard(
                icon: Icons.location_on_outlined,
                title: 'Location access',
                description:
                'Used for journey tracking and sharing your location during safety alerts.',
                color: AppColors.safeGreen,
              ),

              const SizedBox(height: 16),

              _permissionCard(
                icon: Icons.message_outlined,
                title: 'SMS access',
                description:
                'Requested when you use SOS to send alerts to your trusted contacts.',
                color: AppColors.alertRose,
              ),

              const SizedBox(height: 16),

              _permissionCard(
                icon: Icons.lock_outline,
                title: 'Your privacy',
                description:
                'Permissions are requested when their related features are used. You remain in control.',
                color: AppColors.primary,
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: isRequesting ? null : requestLocation,
                  child: isRequesting
                      ? const CircularProgressIndicator()
                      : const Text('Allow Location'),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed:
                  isContinuing ? null : continueToLogin,
                  child: isContinuing
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : const Text('Continue'),
                ),
              ),

              const SizedBox(height: 12),

              const Center(
                child: Text(
                  'You can manage permissions later in Settings.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textGrey,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permissionCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 25),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppColors.textDark,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
