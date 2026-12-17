import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> _saveProfile(User user, {String? name}) async {
    final reference = _db.collection('users').doc(user.uid);
    final existing = await reference.get();
    await reference.set({
      'uid': user.uid,
      'email': user.email,
      'displayName': name ?? user.displayName,
      'photoUrl': user.photoURL,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt':
          existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
      'preferences':
          existing.data()?['preferences'] ??
          {'tripAlerts': true, 'offerUpdates': false},
    }, SetOptions(merge: true));
  }

  Future<Map<String, bool>> loadPreferences() async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to load account settings.');
    final snapshot = await _db.collection('users').doc(user.uid).get();
    final raw = snapshot.data()?['preferences'];
    final values = raw is Map ? raw : const <String, dynamic>{};
    return {
      'tripAlerts': values['tripAlerts'] is bool
          ? values['tripAlerts'] as bool
          : true,
      'offerUpdates': values['offerUpdates'] is bool
          ? values['offerUpdates'] as bool
          : false,
    };
  }

  Future<void> savePreferences({
    required bool tripAlerts,
    required bool offerUpdates,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to save account settings.');
    await _db.collection('users').doc(user.uid).set({
      'preferences': {'tripAlerts': tripAlerts, 'offerUpdates': offerUpdates},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name.trim());
    await credential.user?.reload();
    final user = _auth.currentUser ?? credential.user;
    if (user != null) await _saveProfile(user, name: name.trim());
    return credential;
  }

  Future<UserCredential> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    await google.initialize();
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) throw FirebaseAuthException(code: 'missing-id-token');
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await _auth.signInWithCredential(credential);
    if (result.user != null) await _saveProfile(result.user!);
    return result;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (result.user != null) await _saveProfile(result.user!);
    return result;
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.initialize();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  Future<void> updateProfile({required String name}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final trimmedName = name.trim();
    await user.updateDisplayName(trimmedName);
    await user.reload();
    final refreshedUser = _auth.currentUser ?? user;
    await _saveProfile(refreshedUser, name: trimmedName);
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  User? get currentUser => _auth.currentUser;
}
