import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../shared/widgets/info_tile.dart';
import '../../contacts/presentation/trusted_contacts_page.dart';
import '../../helplines/presentation/helplines_page.dart';
import '../../safety_map/presentation/safety_map_page.dart';
import '../../settings/presentation/settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  Future<void> signOut(BuildContext context) async {
    try {
      await AuthService().logout();

      if (context.mounted) {
        context.go('/login');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign out failed: $e')),
        );
      }
    }
  }

  Future<void> copyUserId(BuildContext context, String uid) async {
    await Clipboard.setData(ClipboardData(text: uid));

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('HerGuard ID copied!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openPage(
              context,
              const SettingsPage(),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 10),

          const CircleAvatar(
            radius: 45,
            backgroundColor: AppColors.lavender,
            child: Icon(
              Icons.person,
              size: 48,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 14),

          Center(
            child: Text(
              user?.displayName ?? 'HerGuard User',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 5),

          Center(
            child: Text(
              user?.email ?? 'No email available',
              style: const TextStyle(
                color: AppColors.textGrey,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your HerGuard ID',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Share this ID with people you want to add as trusted contacts.',
                    style: TextStyle(
                      color: AppColors.textGrey,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          user?.uid ?? 'Not available',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      IconButton(
                        onPressed: user == null
                            ? null
                            : () => copyUserId(context, user.uid),
                        icon: const Icon(Icons.copy),
                        tooltip: 'Copy HerGuard ID',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          InfoTile(
            icon: Icons.people_outline,
            title: 'Trusted Contacts',
            subtitle: 'Manage your trusted contacts',
            onTap: () => openPage(
              context,
              const TrustedContactsPage(),
            ),
          ),

          InfoTile(
            icon: Icons.phone_in_talk_outlined,
            title: 'Emergency Helplines',
            subtitle: 'View emergency numbers',
            onTap: () => openPage(
              context,
              const HelplinesPage(),
            ),
          ),

          InfoTile(
            icon: Icons.map_outlined,
            title: 'Safety Map',
            subtitle: 'Explore safety map preview',
            onTap: () => openPage(
              context,
              const SafetyMapPage(),
            ),
          ),

          InfoTile(
            icon: Icons.settings_outlined,
            title: 'Settings',
            subtitle: 'Manage app preferences',
            onTap: () => openPage(
              context,
              const SettingsPage(),
            ),
          ),

          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: () => signOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.all(15),
            ),
          ),
        ],
      ),
    );
  }
}