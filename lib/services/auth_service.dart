import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  // Register with email and password
  Future<UserModel?> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user == null) return null;

      // Update display name
      await user.updateDisplayName(name);

      // Save user data to Realtime Database
      final userModel = UserModel(
        uid: user.uid,
        name: name,
        email: email,
        role: role,
        createdAt: DateTime.now(),
      );

      await _db.child('users/${user.uid}').set(userModel.toMap());

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }
  Future<bool> updateProfile({
    required String name,
    String? photoUrl,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Update display name in Firebase Auth
      await user.updateDisplayName(name);

      // Update user data in Realtime Database
      await _db.child('users/${user.uid}').update({
        'name': name,
        if (photoUrl != null) 'photoUrl': photoUrl,
      });

      return true;
    } catch (e) {
      print('Error updating profile: $e');
      return false;
    }
  }
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null || user.email == null) return false;

      // Re-authenticate user before changing password
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Change password
      await user.updatePassword(newPassword);

      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw 'Current password is incorrect';
      }
      throw 'Failed to change password: ${e.message}';
    } catch (e) {
      throw 'Failed to change password: $e';
    }
  }

  Future<bool> updatePhotoUrl(String photoUrl) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      await _db.child('users/${user.uid}').update({
        'photoUrl': photoUrl,
      });

      return true;
    } catch (e) {
      print('Error updating photo: $e');
      return false;
    }
  }


  // Sign in with email and password
  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;
      if (user == null) return null;

      // Fetch user data from database
      return await getUserData(user.uid);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthError(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Fetch user data from database
  Future<UserModel?> getUserData(String uid) async {
    final snapshot = await _db.child('users/$uid').get();
    if (!snapshot.exists) return null;
    return UserModel.fromMap(uid, snapshot.value as Map<dynamic, dynamic>);
  }

  // Handle Firebase Auth errors
  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'user-not-found':        // kept for older SDK versions
      case 'wrong-password':        // kept for older SDK versions
      case 'invalid-credential':    // current Firebase behavior
        return 'Invalid email or password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return 'Authentication failed: ${e.message}';  // surface actual message in dev
    }
  }
}