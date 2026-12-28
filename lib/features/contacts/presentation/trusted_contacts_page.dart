
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_colors.dart';
import '../data/contact_request_service.dart';

class TrustedContactsPage extends StatefulWidget {
  const TrustedContactsPage({super.key});

  @override
  State<TrustedContactsPage> createState() =>
      _TrustedContactsPageState();
}

class _TrustedContactsPageState extends State<TrustedContactsPage> {
  final FirestoreService _firestore = FirestoreService();
  final ContactRequestService _requestService =
  ContactRequestService();


  Future<void> sendInvitation() async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Invite HerGuard User'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'HerGuard ID',
            hintText: 'Enter the user ID',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final uid = controller.text.trim();

              if (uid.isEmpty) return;

              try {
                await _requestService.sendInvitation(uid);

                if (!dialogContext.mounted || !mounted) return;

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invitation sent successfully!'),
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted || !mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Invitation failed: $e')),
                );
              }
            },
            child: const Text('Send Invitation'),
          ),
        ],
      ),
    );

    controller.dispose();
  }

  Future<void> respondToInvitation(
      String requestId,
      bool accept,
      ) async {
    try {
      if (accept) {
        await _requestService.acceptInvitation(requestId);
      } else {
        await _requestService.rejectInvitation(requestId);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Invitation accepted!'
                : 'Invitation rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action failed: $e')),
      );
    }
  }

  Future<void> deleteContact(String id) async {
    try {
      await _firestore.deleteTrustedContact(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact deleted.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete contact: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trusted Contacts'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: sendInvitation,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text(
          'Invite User',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Incoming Invitations',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _requestService.getIncomingRequests(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Unable to load invitations: ${snapshot.error}',
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final requests = (snapshot.data?.docs ?? [])
                  .where((doc) => doc.data()['status'] == 'pending')
                  .toList();

              if (requests.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No pending invitations.'),
                );
              }

              return Column(
                children: requests.map((request) {
                  final data = request.data();

                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(
                        data['fromName'] ?? 'HerGuard User',
                      ),
                      subtitle: const Text(
                        'Wants to connect with you',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          respondToInvitation(
                            request.id,
                            value == 'accept',
                          );
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'accept',
                            child: Text('Accept'),
                          ),
                          PopupMenuItem(
                            value: 'reject',
                            child: Text('Reject'),
                          ),
                        ],
                        icon: const Icon(Icons.more_vert),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          const Text(
            'My Saved Contacts',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _firestore.getTrustedContacts(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Unable to load contacts: ${snapshot.error}',
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final contacts = snapshot.data?.docs ?? [];

              if (contacts.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No saved contacts yet.'),
                );
              }

              return Column(
                children: contacts.map((contact) {
                  final data = contact.data();

                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.lavender,
                        child: Icon(
                          Icons.person,
                          color: AppColors.primary,
                        ),
                      ),
                      title: Text(data['name'] ?? 'Unknown'),
                      subtitle: Text(data['phone'] ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => deleteContact(contact.id),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 90),
        ],
      ),
    );
  }
}
