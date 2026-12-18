import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../app.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  bool _isCreatingAccount = false;
  bool _isSubmitting = false;
  bool _hidePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    User? newlyCreatedUser;
    try {
      final auth = FirebaseAuth.instance;
      if (_isCreatingAccount) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        newlyCreatedUser = credential.user;
        if (newlyCreatedUser == null) {
          throw FirebaseAuthException(
            code: 'user-not-created',
            message: 'Firebase did not return the new account.',
          );
        }

        final displayName = _displayName.text.trim();
        final username = _username.text.trim().toLowerCase();
        await newlyCreatedUser.updateDisplayName(displayName);
        final firestore = FirebaseFirestore.instance;
        final usernameRef = firestore.collection('usernames').doc(username);
        final profileRef = firestore.collection('users').doc(newlyCreatedUser.uid);

        await firestore.runTransaction((transaction) async {
          final usernameSnapshot = await transaction.get(usernameRef);
          if (usernameSnapshot.exists) throw const _UsernameUnavailable();
          transaction.set(usernameRef, {'uid': newlyCreatedUser!.uid});
          transaction.set(profileRef, {
            'displayName': displayName,
            'username': username,
            'email': newlyCreatedUser!.email,
            'bio': '',
            'createdAt': FieldValue.serverTimestamp(),
          });
        });
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on _UsernameUnavailable {
      final cleanupError = await _removeUnfinishedAccount(newlyCreatedUser);
      if (mounted) {
        setState(() {
          _errorMessage =
              cleanupError ?? 'That username is already taken.';
        });
      }
    } on FirebaseAuthException catch (error) {
      final cleanupError = await _removeUnfinishedAccount(newlyCreatedUser);
      if (mounted) {
        setState(() {
          _errorMessage = cleanupError == null
              ? _authMessage(error)
              : '${_authMessage(error)} $cleanupError';
        });
      }
    } on FirebaseException catch (error) {
      final cleanupError = await _removeUnfinishedAccount(newlyCreatedUser);
      if (mounted) {
        setState(() {
          _errorMessage =
              'Could not save your profile: ${error.message ?? error.code}'
              '${cleanupError == null ? '' : ' $cleanupError'}';
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<String?> _removeUnfinishedAccount(User? user) async {
    if (user == null) return null;
    try {
      await user.delete();
      return null;
    } on FirebaseAuthException catch (error) {
      return 'Account cleanup could not finish: ${error.message ?? error.code}';
    }
  }

  String _authMessage(FirebaseAuthException error) {
    return switch (error.code) {
      'email-already-in-use' => 'An account already uses this email.',
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' => 'Choose a password with at least 8 characters.',
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        'The email or password is not correct.',
      'network-request-failed' => 'Check your internet connection and try again.',
      _ => error.message ?? 'Authentication failed (${error.code}).',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 720;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: panel,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: const Color(0xFF303039)),
                    ),
                    child: wide
                        ? Row(
                            children: [
                              const Expanded(child: _WelcomePanel()),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(42),
                                  child: _buildForm(),
                                ),
                              ),
                            ],
                          )
                        : Padding(
                            padding: const EdgeInsets.all(24),
                            child: _buildForm(),
                          ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _BrandMark(),
          const SizedBox(height: 28),
          Text(
            _isCreatingAccount ? 'Join the loop.' : 'Welcome back.',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isCreatingAccount
                ? 'Create your account and share your point of view.'
                : 'Sign in to find your people and your next favorite video.',
            style: const TextStyle(color: Colors.white60, height: 1.4),
          ),
          const SizedBox(height: 26),
          if (_isCreatingAccount) ...[
            _field(
              controller: _displayName,
              label: 'Display name',
              icon: Icons.badge_outlined,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Add a display name.'
                  : null,
            ),
            const SizedBox(height: 14),
            _field(
              controller: _username,
              label: 'Username',
              icon: Icons.alternate_email_rounded,
              validator: (value) {
                final username = value?.trim() ?? '';
                if (!RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(username)) {
                  return 'Use 3–24 letters, numbers, or underscores.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
          ],
          _field(
            controller: _email,
            label: 'Email',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              final email = value?.trim() ?? '';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Enter a valid email address.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: _hidePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.length < 8) {
                return 'Use at least 8 characters.';
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: const TextStyle(color: Color(0xFFFF7B8F), height: 1.4),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: hotPink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _isCreatingAccount ? 'Create account' : 'Sign in',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () => setState(() {
                        _isCreatingAccount = !_isCreatingAccount;
                        _errorMessage = null;
                      }),
              child: Text(
                _isCreatingAccount
                    ? 'Already have an account? Sign in'
                    : 'New to Loop? Create an account',
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 570),
      padding: const EdgeInsets.all(44),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B263D), Color(0xFF192B35), Color(0xFF18191F)],
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _BrandMark(),
          SizedBox(height: 110),
          Icon(Icons.play_circle_fill_rounded, color: aqua, size: 62),
          SizedBox(height: 24),
          Text(
            'A little more you.',
            style: TextStyle(
              fontSize: 43,
              height: 1.05,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.6,
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Make it, share it, find your people. Your next favorite moment is one scroll away.',
            style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.6),
          ),
          SizedBox(height: 34),
          Row(
            children: [
              _AccentDot(color: hotPink),
              SizedBox(width: 8),
              _AccentDot(color: aqua),
              SizedBox(width: 8),
              _AccentDot(color: Color(0xFFFFD166)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.play_arrow_rounded, color: aqua, size: 34),
        Text(
          'loop',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
          ),
        ),
      ],
    );
  }
}

class _UsernameUnavailable implements Exception {
  const _UsernameUnavailable();
}
