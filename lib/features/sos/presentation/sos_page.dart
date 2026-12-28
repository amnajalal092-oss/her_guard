
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/firestore_service.dart';
import '../../../core/theme/app_colors.dart';

class SosPage extends StatefulWidget {
  const SosPage({super.key});

  @override
  State<SosPage> createState() => _SosPageState();
}

class _SosPageState extends State<SosPage> {
  final FirestoreService _firestore = FirestoreService();

  static const MethodChannel _smsChannel =
  MethodChannel('com.example.her_guard/sms');

  Position? _position;
  bool _isPreparing = false;
  bool _isSending = false;
  String? _error;

  Future<void> _prepareSos() async {
    setState(() {
      _isPreparing = true;
      _error = null;
      _position = null;
    });

    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception('Please enable device location.');
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission is required.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        _position = position;
        _isPreparing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Current location retrieved.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isPreparing = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<bool> _confirmSending() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Send Emergency SMS?'),
        content: const Text(
          'HerGuard will submit an emergency SMS to all '
              'your saved trusted contacts with your current '
              'location. Standard SMS charges may apply.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.alertRose,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm SOS'),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _sendSosToAllContacts() async {
    if (_position == null || _isSending) return;

    final confirmed = await _confirmSending();

    if (!confirmed || !mounted) return;

    setState(() {
      _isSending = true;
      _error = null;
    });

    try {
      // Request SMS permission.
      var smsPermission = await Permission.sms.status;

      if (!smsPermission.isGranted) {
        smsPermission = await Permission.sms.request();
      }

      if (!smsPermission.isGranted) {
        if (smsPermission.isPermanentlyDenied) {
          throw Exception(
            'SMS permission is permanently denied. '
                'Enable it from app settings.',
          );
        }

        throw Exception('SMS permission was not granted.');
      }

      // Load saved contacts from Firestore.
      final contactSnapshot =
      await _firestore.getTrustedContacts().first;

      final contacts = contactSnapshot.docs;

      if (contacts.isEmpty) {
        throw Exception(
          'No trusted contacts found. Add contacts first.',
        );
      }

      final latitude = _position!.latitude;
      final longitude = _position!.longitude;

      final mapLink =
          'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';

      final message =
          'EMERGENCY ALERT - HerGuard\n'
          'I need assistance. Please contact me as soon as possible.\n'
          'My current location:\n'
          '$mapLink';

      final List<Map<String, dynamic>> smsResults = [];

      int successfulSubmissions = 0;

      // Submit SMS individually.
      for (final contact in contacts) {
        final data = contact.data();

        final name = data['name']?.toString() ?? 'Unknown';
        final phone = data['phone']?.toString() ?? '';

        try {
          if (phone.trim().isEmpty) {
            throw Exception('Missing phone number');
          }

          final result = await _smsChannel.invokeMethod<bool>(
            'sendSms',
            {
              'phone': phone.trim(),
              'message': message,
            },
          );

          if (result != true) {
            throw Exception('SMS submission was not confirmed.');
          }

          successfulSubmissions++;

          smsResults.add({
            'contactName': name,
            'phone': phone,
            'status': 'submitted',
          });
        } catch (e) {
          smsResults.add({
            'contactName': name,
            'phone': phone,
            'status': 'failed',
            'error': e.toString(),
          });
        }
      }

      final String overallStatus;

      if (successfulSubmissions == contacts.length) {
        overallStatus = 'submitted';
      } else if (successfulSubmissions > 0) {
        overallStatus = 'partial';
      } else {
        overallStatus = 'failed';
      }

      // Save SOS event in Firestore.
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please login again.');
      }

      await FirebaseFirestore.instance
          .collection('sosAlerts')
          .add({
        'userId': user.uid,
        'latitude': latitude,
        'longitude': longitude,
        'mapLink': mapLink,
        'status': overallStatus,
        'smsResults': smsResults,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$successfulSubmissions of ${contacts.length} '
                'SMS submissions accepted by Android.',
          ),
          duration: const Duration(seconds: 5),
        ),
      );

      _showResults(smsResults, overallStatus);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSending = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_error!)),
      );
    }
  }

  void _showResults(
      List<Map<String, dynamic>> results,
      String overallStatus,
      ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('SOS Submission Results'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Overall status: $overallStatus'),
              const SizedBox(height: 12),
              ...results.map((result) {
                final submitted =
                    result['status'] == 'submitted';

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    submitted
                        ? Icons.check_circle
                        : Icons.error,
                    color: submitted ? Colors.green : Colors.red,
                  ),
                  title: Text(
                    result['contactName'].toString(),
                  ),
                  subtitle: Text(
                    submitted
                        ? 'SMS submitted to Android'
                        : 'Submission failed',
                  ),
                );
              }),
              const SizedBox(height: 8),
              const Text(
                'Submission does not confirm delivery '
                    'to the recipient.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _callEmergencyNumber(String number) async {
    final uri = Uri(scheme: 'tel', path: number);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open phone dialer.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open dialer: $e')),
      );
    }
  }

  void _resetSos() {
    setState(() {
      _position = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Assistance'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.shield_outlined,
            size: 65,
            color: AppColors.primary,
          ),

          const SizedBox(height: 15),

          Text(
            'Your Safety Matters',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),

          const SizedBox(height: 10),

          const Text(
            'Get your location and prepare an emergency alert.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textGrey),
          ),

          const SizedBox(height: 25),

          Center(
            child: SizedBox(
              width: 165,
              height: 165,
              child: Material(
                color: AppColors.alertRose,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _isPreparing || _isSending ||
                      _position != null
                      ? null
                      : _prepareSos,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: Colors.white,
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isPreparing
                            ? 'PLEASE WAIT'
                            : _position != null
                            ? 'READY'
                            : 'SOS',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          if (_isPreparing || _isSending)
            const Center(
              child: CircularProgressIndicator(),
            ),

          if (_position != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Colors.green,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Location Retrieved',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Latitude: ${_position!.latitude}'),
                    Text('Longitude: ${_position!.longitude}'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              'Trusted Contacts',
              style: TextStyle(
                fontSize: 19,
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
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No trusted contacts found. '
                            'Add contacts first.',
                      ),
                    ),
                  );
                }

                return Column(
                  children: contacts.map((contact) {
                    final data = contact.data();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          data['name']?.toString() ?? 'Unknown',
                        ),
                        subtitle: Text(
                          data['phone']?.toString() ?? '',
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSending
                    ? null
                    : _sendSosToAllContacts,
                icon: const Icon(Icons.send),
                label: Text(
                  _isSending
                      ? 'Sending...'
                      : 'Send SOS to All Contacts',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.alertRose,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),

            OutlinedButton.icon(
              onPressed: _isSending ? null : _resetSos,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset SOS'),
            ),
          ],

          const SizedBox(height: 25),

          const Text(
            'Emergency Services',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Card(
            child: ListTile(
              leading: const Icon(
                Icons.local_police,
                color: AppColors.primary,
              ),
              title: const Text('Police Emergency'),
              subtitle: const Text('15'),
              trailing: const Icon(Icons.call),
              onTap: () => _callEmergencyNumber('15'),
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(
                Icons.medical_services,
                color: AppColors.primary,
              ),
              title: const Text('Rescue Service'),
              subtitle: const Text('1122'),
              trailing: const Icon(Icons.call),
              onTap: () => _callEmergencyNumber('1122'),
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ],

          const SizedBox(height: 20),

          const Text(
            'SMS submission does not guarantee delivery. '
                'Emergency calls require confirmation in the phone app. '
                'HerGuard does not automatically dispatch police or rescue.',
            textAlign: TextAlign.center,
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
