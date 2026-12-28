
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';

class LiveJourneyService {
  final FirebaseDatabase _database = FirebaseDatabase.instanceFor(
    app: FirebaseAuth.instance.app,
    databaseURL:
    'https://herguard-cdd3c-default-rtdb.firebaseio.com/',
  );

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _journeyId;

  String? get journeyId => _journeyId;

  User get _currentUser {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    return user;
  }

  DatabaseReference get _journeyRef =>
      _database.ref('activeJourneys/${_currentUser.uid}');

  DatabaseReference get _accessRef =>
      _database.ref('journeyAccess/${_currentUser.uid}');

  // START LIVE JOURNEY
  Future<void> startSharing(Position position) async {
    final user = _currentUser;

    _journeyId = _database.ref().push().key;

    if (_journeyId == null) {
      throw Exception('Could not create journey session.');
    }

    await _journeyRef.set({
      'journeyId': _journeyId,
      'userId': user.uid,
      'location': {
        'latitude': position.latitude,
        'longitude': position.longitude,
      },
      'active': true,
      'status': 'active',
      'startedAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });
  }

  // UPDATE LIVE GPS LOCATION
  Future<void> updateLocation(Position position) async {
    if (_auth.currentUser == null || _journeyId == null) return;

    await _journeyRef.update({
      'location': {
        'latitude': position.latitude,
        'longitude': position.longitude,
      },
      'updatedAt': ServerValue.timestamp,
    });
  }

  // GIVE A USER PERMISSION TO VIEW LIVE LOCATION
  Future<void> grantLocationAccess(String viewerUid) async {
    final user = _currentUser;
    final targetUid = viewerUid.trim();

    if (targetUid.isEmpty) {
      throw Exception('Please enter a HerGuard ID.');
    }

    if (targetUid == user.uid) {
      throw Exception('You cannot share access with yourself.');
    }

    await _accessRef.child(targetUid).set(true);
  }

  // REVOKE LOCATION ACCESS
  Future<void> revokeLocationAccess(String viewerUid) async {
    final targetUid = viewerUid.trim();

    if (targetUid.isEmpty) return;

    await _accessRef.child(targetUid).remove();
  }

  // LISTEN TO USERS WITH LOCATION ACCESS
  Stream<DatabaseEvent> watchSharedUsers() {
    _currentUser;
    return _accessRef.onValue;
  }

  // COMPLETE JOURNEY
  Future<void> completeJourney() async {
    if (_auth.currentUser == null || _journeyId == null) return;

    await _journeyRef.update({
      'active': false,
      'status': 'completed',
      'location': null,
      'endedAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });

    _journeyId = null;
  }

  // STOP LIVE SHARING WITHOUT MARKING JOURNEY COMPLETED
  Future<void> stopSharing() async {
    if (_auth.currentUser == null || _journeyId == null) return;

    await _journeyRef.update({
      'active': false,
      'status': 'stopped',
      'location': null,
      'endedAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    });

    _journeyId = null;
  }
}
