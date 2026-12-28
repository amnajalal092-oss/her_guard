
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore = FirestoreService();

  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static final Future<void> _googleInitialization =
  _googleSignIn.initialize();

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // REGISTER USER OR OFFICER
  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String role = 'user',
  }) async {
    if (role != 'user' && role != 'officer') {
      throw Exception('Invalid account type.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    try {
      await credential.user!.updateDisplayName(name.trim());

      await _firestore.createUserProfile(
        name: name.trim(),
        email: email.trim(),
        role: role,
      );

      await credential.user!.sendEmailVerification();

      return credential;
    } catch (e) {
      await _auth.signOut();
      rethrow;
    }
  }

  // EMAIL LOGIN
  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // GOOGLE LOGIN - USERS
  Future<UserCredential> signInWithGoogle() async {
    await _googleInitialization;

    final googleUser = await _googleSignIn.authenticate();

    final googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final result = await _auth.signInWithCredential(credential);

    final user = result.user!;

    if (result.additionalUserInfo?.isNewUser == true) {
      await _firestore.createUserProfile(
        name: user.displayName ?? 'User',
        email: user.email ?? '',
        role: 'user',
      );
    }

    return result;
  }

  // PASSWORD RESET
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // LOGOUT
  Future<void> logout() async {
    await _auth.signOut();
  }
}
