import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'favoritesmanager.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  late AuthService _auth;
  late FirebaseFirestore _firestore;
  late FavoritesManager _favMgr;

  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ── After any successful signup: load (empty) favourites then go home ─────

  Future<void> _afterSignup() async {
    _favMgr = FavoritesManager();
    _favMgr.reset();
    await _favMgr.loadFavorites();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  // ── Google sign-up ────────────────────────────────────────────────────────

  Future<void> _signupWithGoogle() async {
    _firestore = FirebaseFirestore.instance;
    _auth = AuthService();
    setState(() => _loading = true);
    try {
      final cred = await _auth.signInWithGoogle();
      if (cred == null) {
        setState(() => _loading = false);
        return;
      }

      // Create Firestore user doc only if it doesn't exist yet.
      final docRef = _firestore.collection('users').doc(cred.user!.uid);
      if (!(await docRef.get()).exists) {
        await docRef.set({
          'username': cred.user!.displayName ?? 'User',
          'email': cred.user!.email ?? '',
          'profile_pic': cred.user!.photoURL ?? '',
          'created_at': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      await _afterSignup();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_googleMsg(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('Google sign-up failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _googleMsg(String code) {
    switch (code) {
      case 'popup-closed-by-user':
      case 'sign_in_canceled':
        return 'Sign-in cancelled.';
      case 'popup-blocked':
        return 'Popup blocked — please allow popups.';
      case 'account-exists-with-different-credential':
        return 'Account already exists with this email.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      default:
        return 'Google sign-up failed.';
    }
  }

  // ── Email / password sign-up ──────────────────────────────────────────────

  Future<void> _signupWithEmail() async {
    final username = _usernameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (username.isEmpty) {
      _showSnack('Please enter a username.');
      return;
    }
    if (email.isEmpty) {
      _showSnack('Please enter an email.');
      return;
    }
    if (password.isEmpty) {
      _showSnack('Please enter a password.');
      return;
    }

    _firestore = FirebaseFirestore.instance;
    _auth = AuthService();
    setState(() => _loading = true);
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await cred.user!.updateDisplayName(username);

      // Persist user profile to Firestore.
      await _firestore.collection('users').doc(cred.user!.uid).set({
        'username': username,
        'email': email,
        'profile_pic': '',
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      await _afterSignup();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_emailMsg(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('An error occurred: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _emailMsg(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'That email is already in use.';
      case 'weak-password':
        return 'Password too weak — use 6+ characters.';
      case 'invalid-email':
        return 'Invalid email address.';
      default:
        return 'Sign-up failed. Please try again.';
    }
  }

  // ── Snackbar helpers ──────────────────────────────────────────────────────

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red),
      );

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),

              // Logo
              Center(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.deepPurple,
                        Colors.blue,
                        Colors.transparent
                      ],
                      stops: [0.0, 0.5, 1.0],
                    ),
                  ),
                  child: Center(
                    child: Image.asset(
                      'assets/logo.png',
                      width: 150,
                      height: 150,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.rocket_launch,
                          size: 50,
                          color: Colors.white),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),
              const Text('Sign Up',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Create your ExoQuest account',
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 26),

              _field(controller: _usernameCtrl, hint: 'Enter Your Username'),
              const SizedBox(height: 16),
              _field(
                  controller: _emailCtrl,
                  hint: 'Enter Your Email',
                  type: TextInputType.emailAddress),
              const SizedBox(height: 16),
              _field(
                controller: _passwordCtrl,
                hint: 'Enter Your Password',
                obscure: _obscurePassword,
                suffix: IconButton(
                  icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.grey),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              const SizedBox(height: 24),

              _primaryBtn('Sign Up', _signupWithEmail),
              const SizedBox(height: 24),

              // → Login link
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?  ',
                        style: TextStyle(fontSize: 14)),
                    GestureDetector(
                      onTap: _loading
                          ? null
                          : () =>
                              Navigator.pushReplacementNamed(context, '/login'),
                      child: Text('Login',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _loading
                                ? Colors.grey
                                : const Color(0xFF6C63FF),
                          )),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              _orDivider(),
              const SizedBox(height: 28),

              _googleBtn('Sign up with Google', _signupWithGoogle),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // ── Reusable sub-widgets ──────────────────────────────────────────────────

  Widget _field({
    required TextEditingController controller,
    required String hint,
    TextInputType? type,
    bool obscure = false,
    Widget? suffix,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey[300]!),
    );
    return TextField(
      controller: controller,
      enabled: !_loading,
      keyboardType: type,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400]),
        filled: true,
        fillColor: Colors.grey[50],
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        suffixIcon: suffix,
      ),
    );
  }

  Widget _primaryBtn(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C63FF),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: _loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(Colors.white)))
            : Text(label,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
      ),
    );
  }

  Widget _orDivider() {
    return Row(children: [
      Expanded(child: Container(height: 1, color: Colors.grey[300])),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('OR',
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
      ),
      Expanded(child: Container(height: 1, color: Colors.grey[300])),
    ]);
  }

  Widget _googleBtn(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : onPressed,
        icon: Image.asset('assets/google_logo.png',
            height: 24,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.login, color: Colors.black87)),
        label: Text(label,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey[300]!),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
