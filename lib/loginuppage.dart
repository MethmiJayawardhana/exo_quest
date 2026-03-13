import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service.dart';
import 'favoritesmanager.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late AuthService _auth;
  late FavoritesManager _favMgr;

  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ── After any successful login: reload favourites then go home ────────────

  Future<void> _afterLogin() async {
    _favMgr = FavoritesManager();
    _favMgr.reset();
    await _favMgr.loadFavorites();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/home');
  }

  // ── Google sign-in ────────────────────────────────────────────────────────

  Future<void> _loginWithGoogle() async {
    _auth = AuthService();
    setState(() => _loading = true);
    try {
      final cred = await _auth.signInWithGoogle();
      if (cred == null) {
        setState(() => _loading = false);
        return;
      }
      if (!mounted) return;
      await _afterLogin();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_googleErrorMessage(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _googleErrorMessage(String code) {
    switch (code) {
      case 'popup-closed-by-user':
      case 'sign_in_canceled':
        return 'Sign-in cancelled.';
      case 'popup-blocked':
        return 'Popup blocked — please allow popups.';
      case 'network-request-failed':
        return 'Network error. Check your connection.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email.';
      default:
        return 'Google sign-in failed.';
    }
  }

  // ── Email / password login ────────────────────────────────────────────────

  Future<void> _loginWithEmail() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (email.isEmpty) {
      _showSnack('Please enter an email.');
      return;
    }
    if (password.isEmpty) {
      _showSnack('Please enter a password.');
      return;
    }

    _auth = AuthService();
    setState(() => _loading = true);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      if (!mounted) return;
      await _afterLogin();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showError(_emailErrorMessage(e.code));
    } catch (e) {
      if (!mounted) return;
      _showError('An error occurred: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _emailErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Wrong password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      default:
        return 'Login failed. Please try again.';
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
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 30),

              // Logo
              Center(
                child: Container(
                  width: 250,
                  height: 250,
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

              const SizedBox(height: 20),
              const Text('Login',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Welcome back to ExoQuest',
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 24),

              // Email field
              _field(
                  controller: _emailCtrl,
                  hint: 'Enter Your Username / Email',
                  type: TextInputType.emailAddress),
              const SizedBox(height: 16),

              // Password field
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
              const SizedBox(height: 20),

              // Login button
              _primaryBtn('Login', _loginWithEmail),
              const SizedBox(height: 20),

              // → Sign up link
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account?  ",
                        style: TextStyle(fontSize: 14)),
                    GestureDetector(
                      onTap: _loading
                          ? null
                          : () => Navigator.pushReplacementNamed(
                              context, '/signup'),
                      child: Text('Signup',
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
              const SizedBox(height: 26),

              _orDivider(),
              const SizedBox(height: 26),

              // Google button
              _googleBtn('Login with Google', _loginWithGoogle),
              const SizedBox(height: 28),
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
