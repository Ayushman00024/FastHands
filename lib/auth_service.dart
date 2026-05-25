import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Google Sign In — works for Web
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();

      // Optional: add scopes
      googleProvider.addScope('email');
      googleProvider.addScope('profile');

      // Use popup for web
      return await _auth.signInWithPopup(googleProvider);
    } catch (e) {
      print('Google Sign In Error: $e');
      return null;
    }
  }

  Future<bool> isNewUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return true;
    final data = doc.data();
    return data?['isProfileComplete'] != true;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
