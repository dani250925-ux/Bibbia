import 'package:firebase_auth/firebase_auth.dart';

abstract interface class AuthRepository {
  Stream<User?> authStateChanges();
  Future<UserCredential> signInWithEmail(String email, String password);
  Future<UserCredential> signInWithEmailAndLinkLocal(
    String email,
    String password,
  );
  Future<UserCredential> createAccount(String email, String password);
  Future<UserCredential> createAccountAndLinkLocal(
    String email,
    String password,
  );
  Future<UserCredential> signInWithGoogle();
  Future<UserCredential> signInWithGoogleAndLinkLocal();
  Future<UserCredential> signInWithApple();
  Future<UserCredential> signInWithAppleAndLinkLocal();
  Future<void> signOut();
}
