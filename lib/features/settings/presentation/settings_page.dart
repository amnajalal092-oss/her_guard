import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool notifications = true;
  bool journeyReminders = true;
  bool locationSharing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Preferences',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 15),
          SwitchListTile(
            title: const Text('Notifications'),
            value: notifications,
            onChanged: (value) {
              setState(() => notifications = value);
            },
          ),
          SwitchListTile(
            title: const Text('Journey Reminders'),
            value: journeyReminders,
            onChanged: (value) {
              setState(() => journeyReminders = value);
            },
          ),
          SwitchListTile(
            title: const Text('Location Sharing'),
            subtitle: const Text('Demo preference only'),
            value: locationSharing,
            onChanged: (value) {
              setState(() => locationSharing = value);
            },
          ),
          const Divider(height: 35),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined),
            title: Text('Privacy Policy'),
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('About HerGuard'),
            subtitle: Text('Safe. Heard. Protected.'),
          ),
          const SizedBox(height: 15),
          const Text(
            'Preferences are temporary and reset when the app restarts.',
            style: TextStyle(color: AppColors.textGrey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}