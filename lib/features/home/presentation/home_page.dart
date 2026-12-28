
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../sos/presentation/sos_page.dart';
import '../../safe_journey/presentation/journey_page.dart';
import '../../complaints/presentation/complaint_form_page.dart';
import '../../complaints/presentation/complaint_tracking_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HerGuard'),
        actions: [
          IconButton(
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.home_outlined),
            tooltip: 'Home',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Safe. Heard. Protected.',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 25),

            Text(
              'Your safety matters.',
              style: Theme.of(context).textTheme.headlineLarge,
            ),

            const SizedBox(height: 8),

            const Text(
              'Your personal safety companion, whenever you need it.',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 35),

            Center(
              child: GestureDetector(
                onTap: () => openPage(
                  context,
                  const SosPage(),
                ),
                child: Container(
                  height: 190,
                  width: 190,
                  decoration: BoxDecoration(
                    color: AppColors.alertRose,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.alertRose.withValues(alpha: 0.25),
                        blurRadius: 25,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 55,
                        color: Colors.white,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'SOS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            const Center(
              child: Text(
                'Emergency assistance interface preview',
                style: TextStyle(
                  color: AppColors.textGrey,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 35),

            Text(
              'Your Safety Tools',
              style: Theme.of(context).textTheme.headlineMedium,
            ),

            const SizedBox(height: 15),

            _buildToolCard(
              context,
              Icons.route_outlined,
              'Safe Journey',
              'Plan and monitor your journey.',
                  () => openPage(context, const JourneyPage()),
            ),

            _buildToolCard(
              context,
              Icons.report_problem_outlined,
              'Report an Incident',
              'Document and report safety concerns.',
                  () => openPage(context, const ComplaintFormPage()),
            ),

            _buildToolCard(
              context,
              Icons.description_outlined,
              'My Complaints',
              'Track your submitted complaints.',
                  () => openPage(context, const ComplaintTrackingPage()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolCard(
      BuildContext context,
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
      ) {
    return Card(
      color: AppColors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          icon,
          color: AppColors.primary,
          size: 28,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
      ),
    );
  }
}
