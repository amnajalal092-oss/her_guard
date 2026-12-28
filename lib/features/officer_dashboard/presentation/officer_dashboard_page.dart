import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_colors.dart';

class OfficerDashboardPage extends StatelessWidget {
  const OfficerDashboardPage({super.key});

  static const List<String> _statuses = [
    'Submitted',
    'Under Review',
    'In Progress',
    'Resolved',
    'Rejected',
  ];

  Future<void> _updateStatus(
      BuildContext context,
      FirestoreService firestore,
      String complaintId,
      String status,
      ) async {
    try {
      await firestore.updateComplaintStatus(
        complaintId: complaintId,
        status: status,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to $status')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $e')),
      );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      context.go('/login');
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign out failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();

    return FutureBuilder<bool>(
      future: firestore.isApprovedOfficer(),
      builder: (context, officerSnapshot) {
        if (officerSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (officerSnapshot.hasError || officerSnapshot.data != true) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Officer Dashboard'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Sign Out',
                  onPressed: () => _signOut(context),
                ),
              ],
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Access denied. Only approved officers can access this dashboard.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Officer Dashboard'),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Sign Out',
                onPressed: () => _signOut(context),
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: firestore.getAllComplaints(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error loading complaints: ${snapshot.error}'),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final complaints = snapshot.data?.docs.toList() ?? [];

              complaints.sort((a, b) {
                final dateA = a.data()['createdAt'] as Timestamp?;
                final dateB = b.data()['createdAt'] as Timestamp?;

                return (dateB?.millisecondsSinceEpoch ?? 0)
                    .compareTo(dateA?.millisecondsSinceEpoch ?? 0);
              });

              final total = complaints.length;

              final resolved = complaints
                  .where((doc) => doc.data()['status'] == 'Resolved')
                  .length;

              final pending = complaints
                  .where((doc) =>
              doc.data()['status'] == 'Submitted' ||
                  doc.data()['status'] == 'Under Review')
                  .length;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'Welcome, Officer',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Review complaints and manage their status.',
                  ),

                  const SizedBox(height: 22),

                  // SUMMARY CARDS

                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          'Total',
                          total,
                          Icons.assignment_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _summaryCard(
                          'Pending',
                          pending,
                          Icons.pending_actions,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _summaryCard(
                          'Resolved',
                          resolved,
                          Icons.check_circle_outline,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  const Text(
                    'All Complaints',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (complaints.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(25),
                        child: Center(
                          child: Text(
                            'No submitted complaints available.',
                          ),
                        ),
                      ),
                    )
                  else
                    ...complaints.map((doc) {
                      final complaint = doc.data();

                      final category =
                          complaint['category'] ?? 'Unknown Category';

                      final location =
                          complaint['location'] ?? 'Not provided';

                      final description =
                          complaint['description'] ?? 'No description';

                      final status =
                          complaint['status'] ?? 'Submitted';

                      final createdAt =
                      complaint['createdAt'] as Timestamp?;

                      final dateText = createdAt == null
                          ? 'Date unavailable'
                          : createdAt.toDate().toString().substring(0, 16);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.assignment_outlined,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      category.toString(),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text('Location: $location'),

                              const SizedBox(height: 6),

                              Text('Description: $description'),

                              const SizedBox(height: 6),

                              Text('Date: $dateText'),

                              const SizedBox(height: 14),

                              const Text(
                                'Update Complaint Status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 8),

                              DropdownButtonFormField<String>(
                                initialValue: _statuses.contains(status)
                                    ? status
                                    : 'Submitted',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: _statuses.map((item) {
                                  return DropdownMenuItem<String>(
                                    value: item,
                                    child: Text(item),
                                  );
                                }).toList(),
                                onChanged: (newStatus) {
                                  if (newStatus == null ||
                                      newStatus == status) {
                                    return;
                                  }

                                  _updateStatus(
                                    context,
                                    firestore,
                                    doc.id,
                                    newStatus,
                                  );
                                },
                              ),

                              const SizedBox(height: 8),

                              Text(
                                'Complaint ID: ${doc.id}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _summaryCard(String title, int count, IconData icon) {
    return Card(
      color: AppColors.lavender,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 8,
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 24),

            const SizedBox(height: 8),

            Text(
              '$count',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              title,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}