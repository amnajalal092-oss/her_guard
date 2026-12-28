
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ContactRequestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User get _currentUser {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    return user;
  }

  // SEND INVITATION
  Future<void> sendInvitation(String targetUid) async {
    final user = _currentUser;
    final receiverUid = targetUid.trim();

    if (receiverUid.isEmpty) {
      throw Exception('Please enter a HerGuard ID.');
    }

    if (receiverUid == user.uid) {
      throw Exception('You cannot add yourself.');
    }

    final profile = await _db
        .collection('users')
        .doc(user.uid)
        .get();

    if (!profile.exists) {
      throw Exception('Your user profile was not found.');
    }

    final senderName =
        profile.data()?['name'] ?? 'HerGuard User';

    final requestId = '${user.uid}_$receiverUid';

    final requestRef =
    _db.collection('contactRequests').doc(requestId);

    final existingRequest = await requestRef.get();

    if (existingRequest.exists) {
      throw Exception('An invitation already exists.');
    }

    await requestRef.set({
      'fromUid': user.uid,
      'fromName': senderName,
      'toUid': receiverUid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // RECEIVE PENDING INVITATIONS
  Stream<QuerySnapshot<Map<String, dynamic>>>
  getIncomingRequests() {
    final user = _currentUser;

    return _db
        .collection('contactRequests')
        .where('toUid', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // ACCEPT INVITATION
  Future<void> acceptInvitation(String requestId) async {
    final user = _currentUser;

    final requestRef =
    _db.collection('contactRequests').doc(requestId);

    final request = await requestRef.get();

    if (!request.exists || request.data()?['toUid'] != user.uid) {
      throw Exception('Invitation not found or unauthorized.');
    }

    if (request.data()?['status'] != 'pending') {
      throw Exception('This invitation is no longer pending.');
    }

    await requestRef.update({
      'status': 'accepted',
      'respondedAt': FieldValue.serverTimestamp(),
    });
  }

  // REJECT INVITATION
  Future<void> rejectInvitation(String requestId) async {
    final user = _currentUser;

    final requestRef =
    _db.collection('contactRequests').doc(requestId);

    final request = await requestRef.get();

    if (!request.exists || request.data()?['toUid'] != user.uid) {
      throw Exception('Invitation not found or unauthorized.');
    }

    if (request.data()?['status'] != 'pending') {
      throw Exception('This invitation is no longer pending.');
    }

    await requestRef.update({
      'status': 'rejected',
      'respondedAt': FieldValue.serverTimestamp(),
    });
  }
}
