import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';
import 'package:exo_quest/features/home/views/home_page.dart';
import 'package:exo_quest/features/auth/views/login_page.dart';

/// Sits at the /auth route. Listens to Firebase auth state and routes
/// the user to HomePage (logged in) or LoginPage (logged out).
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;

        if (user != null) {
          return FutureBuilder<void>(
            future: FavoritesManager().loadFavorites(),
            builder: (context, favSnap) {
              if (favSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                    body: Center(child: CircularProgressIndicator()));
              }
              return const HomePage();
            },
          );
        }

        FavoritesManager().reset();
        return const LoginPage();
      },
    );
  }
}
