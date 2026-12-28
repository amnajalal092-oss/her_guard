
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';

class HelplinesPage extends StatelessWidget {
  const HelplinesPage({super.key});

  Future<void> _makeCall(
      BuildContext context,
      String number,
      ) async {
    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: number,
    );

    try {
      final launched = await launchUrl(
        phoneUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open phone dialer.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Phone dialer is not available on this device.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Helplines'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Help Is Available',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Emergency contact information for Pakistan.',
          ),

          const SizedBox(height: 25),

          helplineCard(
            context,
            'Police Emergency',
            '15',
            Icons.local_police_outlined,
          ),

          helplineCard(
            context,
            'Rescue Service',
            '1122',
            Icons.health_and_safety_outlined,
          ),

          const SizedBox(height: 15),

          const Text(
            'Tap a helpline to open your phone dialer. '
                'Check service availability in your area.',
            style: TextStyle(
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget helplineCard(
      BuildContext context,
      String title,
      String number,
      IconData icon,
      ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),

        leading: CircleAvatar(
          backgroundColor: AppColors.lavender,
          child: Icon(
            icon,
            color: AppColors.primary,
          ),
        ),

        title: Text(title),

        subtitle: Text(
          number,
          style: const TextStyle(
            fontSize: 22,
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),

        trailing: const Icon(
          Icons.call_outlined,
          color: AppColors.primary,
        ),

        onTap: () => _makeCall(context, number),
      ),
    );
  }
}
