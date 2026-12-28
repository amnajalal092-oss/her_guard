
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../complaints/presentation/complaint_form_page.dart';
import '../../complaints/presentation/complaint_tracking_page.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports & Complaints')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Your Voice Matters.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Report incidents and keep track of your complaints.',
            style: TextStyle(color: AppColors.textGrey),
          ),
          const SizedBox(height: 25),

          _actionCard(
            context,
            Icons.edit_document,
            'File a Complaint',
            'Submit details about an incident.',
                () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ComplaintFormPage(),
                ),
              );
            },
          ),

          _actionCard(
            context,
            Icons.track_changes,
            'Track My Complaints',
            'View complaint progress and status.',
                () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ComplaintTrackingPage(),
                ),
              );
            },
          ),

          _actionCard(
            context,
            Icons.info_outline,
            'Reporting Guidelines',
            'Learn what information to include.',
                () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Reporting Guidelines'),
                  content: const Text(
                    'Provide clear and accurate information. '
                        'Only share details you are comfortable '
                        'submitting. Avoid including unnecessary '
                        'private information.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _actionCard(
      BuildContext context,
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
      ) {
    return Card(
      color: AppColors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.all(15),
        leading: Icon(icon, color: AppColors.primary, size: 30),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
