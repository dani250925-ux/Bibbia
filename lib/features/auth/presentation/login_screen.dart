import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isCreatingAccount = false;
  bool _linkLocalData = false;
  bool _isBusy = false;
  String? _errorMessage;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await action();
      if (mounted) context.go('/');
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message ?? error.code);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final firebaseError = ref.watch(firebaseInitializationErrorProvider);
    final firebaseAvailable = ref.watch(firebaseAvailableProvider);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.menu_book_rounded,
                        size: 54, color: theme.colorScheme.secondary),
                    const SizedBox(height: 16),
                    Text(
                      l10n.appTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.welcome, textAlign: TextAlign.center),
                    if (firebaseError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        '${l10n.error}: $firebaseError',
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (!firebaseAvailable) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.cloudAccountUnavailable,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(labelText: l10n.email),
                      validator: (value) =>
                          value == null || !value.contains('@')
                              ? l10n.error
                              : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(labelText: l10n.password),
                      validator: (value) =>
                          value == null || value.length < 6 ? l10n.error : null,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _linkLocalData,
                      onChanged: _isBusy || !firebaseAvailable
                          ? null
                          : (value) =>
                              setState(() => _linkLocalData = value ?? false),
                      title: Text(l10n.linkLocalData),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                    if (_errorMessage case final message?) ...[
                      const SizedBox(height: 12),
                      Text(message,
                          style: TextStyle(color: theme.colorScheme.error)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _isBusy || !firebaseAvailable
                          ? null
                          : () {
                              if (!_formKey.currentState!.validate()) return;
                              _run(() async {
                                final repository =
                                    ref.read(authRepositoryProvider);
                                if (_isCreatingAccount) {
                                  if (_linkLocalData) {
                                    await repository.createAccountAndLinkLocal(
                                      _email.text,
                                      _password.text,
                                    );
                                  } else {
                                    await repository.createAccount(
                                      _email.text,
                                      _password.text,
                                    );
                                  }
                                } else if (_linkLocalData) {
                                  await repository.signInWithEmailAndLinkLocal(
                                    _email.text,
                                    _password.text,
                                  );
                                } else {
                                  await repository.signInWithEmail(
                                    _email.text,
                                    _password.text,
                                  );
                                }
                              });
                            },
                      child: _isBusy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isCreatingAccount
                              ? l10n.createAccount
                              : l10n.signIn),
                    ),
                    TextButton(
                      onPressed: _isBusy || !firebaseAvailable
                          ? null
                          : () => setState(
                                () => _isCreatingAccount = !_isCreatingAccount,
                              ),
                      child: Text(_isCreatingAccount
                          ? l10n.signIn
                          : l10n.createAccount),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isBusy || !firebaseAvailable
                          ? null
                          : () => _run(() async {
                                final repository =
                                    ref.read(authRepositoryProvider);
                                if (_linkLocalData) {
                                  await repository
                                      .signInWithGoogleAndLinkLocal();
                                } else {
                                  await repository.signInWithGoogle();
                                }
                              }),
                      icon: const Icon(Icons.g_mobiledata, size: 28),
                      label: Text(l10n.signInWithGoogle),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isBusy || !firebaseAvailable
                          ? null
                          : () => _run(() async {
                                final repository =
                                    ref.read(authRepositoryProvider);
                                if (_linkLocalData) {
                                  await repository
                                      .signInWithAppleAndLinkLocal();
                                } else {
                                  await repository.signInWithApple();
                                }
                              }),
                      icon: const Icon(Icons.phone_iphone),
                      label: Text(l10n.signInWithApple),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
