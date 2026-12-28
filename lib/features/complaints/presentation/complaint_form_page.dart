import 'package:flutter/material.dart';

import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_colors.dart';

class ComplaintFormPage extends StatefulWidget {
  const ComplaintFormPage({super.key});

  @override
  State<ComplaintFormPage> createState() => _ComplaintFormPageState();
}

class _ComplaintFormPageState extends State<ComplaintFormPage> {
  final FirestoreService _firestore = FirestoreService();

  final locationController = TextEditingController();
  final descriptionController = TextEditingController();

  String category = 'Harassment';
  bool isSubmitting = false;

  final categories = [
    'Harassment',
    'Workplace Discrimination',
    'Bullying',
    'Safety Concern',
    'Other',
  ];

  Future<void> submitComplaint() async {
    if (locationController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all fields.')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      final complaintId = await _firestore.submitComplaint(
        category: category,
        location: locationController.text.trim(),
        description: descriptionController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Complaint submitted. ID: $complaintId'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('File a Complaint')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Report an Incident',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),

          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(
              labelText: 'Complaint Category',
              border: OutlineInputBorder(),
            ),
            items: categories.map((item) {
              return DropdownMenuItem(
                value: item,
                child: Text(item),
              );
            }).toList(),
            onChanged: isSubmitting
                ? null
                : (value) {
              if (value != null) {
                setState(() => category = value);
              }
            },
          ),

          const SizedBox(height: 18),

          TextField(
            controller: locationController,
            enabled: !isSubmitting,
            decoration: const InputDecoration(
              labelText: 'Incident Location',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 18),

          TextField(
            controller: descriptionController,
            enabled: !isSubmitting,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Describe the Incident',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 25),

          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : submitComplaint,
              child: isSubmitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Submit Complaint'),
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Your complaint is saved to your HerGuard account. '
                'It is not automatically forwarded to an authority.',
            style: TextStyle(
              color: AppColors.textGrey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}