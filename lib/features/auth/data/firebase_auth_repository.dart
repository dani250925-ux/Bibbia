import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  Future<UserCredential> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  @override
  Future<UserCredential> createAccount(String email, String password) =>
      _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

  @override
  Future<UserCredential> signInWithGoogle() async {
    final account = await GoogleSignIn().signIn();
    if (account == null) {
      throw FirebaseAuthException(
        code: 'sign-in-cancelled',
        message: 'Google sign-in was cancelled.',
      );
    }
    final authentication = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: authentication.accessToken,
      idToken: authentication.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  @override
  Future<UserCredential> signInWithApple() async {
    final webAuthenticationOptions = _appleWebOptions;
    final authorization = await SignInWithApple.getAppleIDCredential(
      scopes: const [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      webAuthenticationOptions: webAuthenticationOptions,
    );
    final credential = OAuthProvider('apple.com').credential(
      idToken: authorization.identityToken,
      accessToken: authorization.authorizationCode,
    );
    return _auth.signInWithCredential(credential);
  }

  WebAuthenticationOptions? get _appleWebOptions {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    const serviceId = String.fromEnvironment('APPLE_SERVICE_ID');
    const redirectUri = String.fromEnvironment('APPLE_REDIRECT_URI');
    if (serviceId.isEmpty || redirectUri.isEmpty) {
      throw StateError(
        'Configure APPLE_SERVICE_ID and APPLE_REDIRECT_URI for Android Apple sign-in.',
      );
    }
    final uri = Uri.tryParse(redirectUri);
    if (uri == null || uri.scheme != 'https') {
      throw StateError('APPLE_REDIRECT_URI must be a valid HTTPS URL.');
    }
    return WebAuthenticationOptions(
      clientId: serviceId,
      redirectUri: uri,
    );
  }

  @override
  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }
}
