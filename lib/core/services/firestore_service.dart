
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User get _currentUser {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    return user;
  }

  // CREATE USER OR OFFICER PROFILE

  Future<void> createUserProfile({
    required String name,
    required String email,
    String role = 'user',
  }) async {
    final user = _currentUser;

    if (role != 'user' && role != 'officer') {
      throw Exception('Invalid account type.');
    }

    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // GET USER PROFILE

  Future<DocumentSnapshot<Map<String, dynamic>>> getUserProfile(
      String uid,
      ) async {
    return _db.collection('users').doc(uid).get();
  }

  // CHECK OFFICER ROLE
  // Old method name retained for compatibility with other screens.

  Future<bool> isApprovedOfficer() async {
    final user = _currentUser;

    final doc = await _db.collection('users').doc(user.uid).get();

    if (!doc.exists) return false;

    return doc.data()?['role'] == 'officer';
  }

  // TRUSTED CONTACTS

  CollectionReference<Map<String, dynamic>> _contactsCollection(
      String uid,
      ) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('trustedContacts');
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTrustedContacts() {
    final user = _currentUser;

    return _contactsCollection(user.uid).snapshots();
  }

  Future<void> addTrustedContact({
    required String name,
    required String phone,
  }) async {
    final user = _currentUser;

    await _contactsCollection(user.uid).add({
      'name': name.trim(),
      'phone': phone.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTrustedContact(String contactId) async {
    final user = _currentUser;

    await _contactsCollection(user.uid).doc(contactId).delete();
  }

  // COMPLAINTS - USER

  Future<String> submitComplaint({
    required String category,
    required String location,
    required String description,
  }) async {
    final user = _currentUser;

    final doc = await _db.collection('complaints').add({
      'userId': user.uid,
      'category': category,
      'location': location.trim(),
      'description': description.trim(),
      'status': 'Submitted',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMyComplaints() {
    final user = _currentUser;

    return _db
        .collection('complaints')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }

  // COMPLAINTS - OFFICER

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllComplaints() {
    _currentUser;

    return _db.collection('complaints').snapshots();
  }

  Future<void> updateComplaintStatus({
    required String complaintId,
    required String status,
  }) async {
    const allowedStatuses = [
      'Submitted',
      'Under Review',
      'In Progress',
      'Resolved',
      'Rejected',
    ];

    if (!allowedStatuses.contains(status)) {
      throw Exception('Invalid complaint status.');
    }

    await _db
        .collection('complaints')
        .doc(complaintId)
        .update({
      'status': status,
    });
  }
}
