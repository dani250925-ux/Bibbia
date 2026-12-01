import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'local_identity_repository.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._identity);

  final FirebaseAuth _auth;
  final LocalIdentityRepository _identity;
  Completer<void>? _identityTransition;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges().asyncMap(
        (user) async {
          final transition = _identityTransition;
          if (transition != null) {
            await transition.future;
            return user;
          }
          if (user == null) {
            await _identity.switchToLocalOnly();
          } else {
            await _identity.activateRemoteAccount(user.uid);
          }
          return user;
        },
      );

  @override
  Future<UserCredential> signInWithEmail(String email, String password) =>
      _authenticate(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  @override
  Future<UserCredential> signInWithEmailAndLinkLocal(
    String email,
    String password,
  ) =>
      _authenticate(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
        linkCurrentLocal: true,
      );

  @override
  Future<UserCredential> createAccount(String email, String password) =>
      _authenticate(
        () => _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  @override
  Future<UserCredential> createAccountAndLinkLocal(
    String email,
    String password,
  ) =>
      _authenticate(
        () => _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
        linkCurrentLocal: true,
      );

  @override
  Future<UserCredential> signInWithGoogle() => _authenticate(_googleCredential);

  @override
  Future<UserCredential> signInWithGoogleAndLinkLocal() =>
      _authenticate(_googleCredential, linkCurrentLocal: true);

  Future<UserCredential> _googleCredential() async {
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
  Future<UserCredential> signInWithApple() => _authenticate(_appleCredential);

  @override
  Future<UserCredential> signInWithAppleAndLinkLocal() =>
      _authenticate(_appleCredential, linkCurrentLocal: true);

  Future<UserCredential> _appleCredential() async {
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
    final transition = Completer<void>();
    _identityTransition = transition;
    try {
      await GoogleSignIn().signOut();
      await _auth.signOut();
      await _identity.switchToLocalOnly();
    } finally {
      transition.complete();
      if (identical(_identityTransition, transition)) {
        _identityTransition = null;
      }
    }
  }

  Future<UserCredential> _authenticate(
    Future<UserCredential> Function() action, {
    bool linkCurrentLocal = false,
  }) async {
    final transition = Completer<void>();
    _identityTransition = transition;
    try {
      final credential = await action();
      final uid = credential.user?.uid;
      if (uid == null) throw StateError('Authentication returned no user.');
      if (!linkCurrentLocal) {
        await _identity.activateRemoteAccount(uid);
        return credential;
      }
      try {
        await _identity.linkCurrentAccount(uid);
      } catch (error, stackTrace) {
        try {
          await _identity.activateRemoteAccount(uid);
        } catch (activationError, activationStack) {
          Object? signOutError;
          try {
            await _auth.signOut();
          } catch (error) {
            signOutError = error;
          }
          await _identity.switchToLocalOnly();
          Error.throwWithStackTrace(
            StateError(
              'Local account linking failed ($error), and selecting the '
              'authenticated account also failed ($activationError).'
              '${signOutError == null ? '' : ' Firebase sign-out also failed: $signOutError'}',
            ),
            activationStack,
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
      return credential;
    } finally {
      transition.complete();
      if (identical(_identityTransition, transition)) {
        _identityTransition = null;
      }
    }
  }
}
