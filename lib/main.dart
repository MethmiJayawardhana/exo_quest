import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'homepage.dart';
import 'aboutapp.dart';
import 'searchapp.dart';
import 'favouritepage.dart';
import 'signuppage.dart';
import 'loginuppage.dart';
import 'loadingpage.dart';
import 'favoritesmanager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ExoQuest',
      home: LoadingScreen(),
      routes: {
        '/auth': (_) => const AuthWrapper(),
        '/home': (_) => const HomePage(),
        '/favourites': (_) => const FavouritePage(),
        '/about': (_) => const AboutPage(),
        '/search': (_) => const SearchPage(),
        '/signup': (_) => const SignupPage(),
        '/login': (_) => const LoginPage(),
      },
    );
  }
}

// ─────────────────────────── AUTH WRAPPER ─────────────────────────────────────
//
// Sits at /auth.  Listens to Firebase auth state:
//   • Loading   → spinner
//   • Logged in → load this user's Firestore favourites, then show HomePage
//   • Logged out→ clear cached favourites, show LoginPage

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
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user != null) {
          // User just (re-)authenticated — load their favourites then go home.
          return FutureBuilder<void>(
            future: FavoritesManager().loadFavorites(),
            builder: (context, favSnap) {
              if (favSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              return const HomePage();
            },
          );
        }

        // Signed out — wipe in-memory cache so next user starts fresh.
        FavoritesManager().reset();
        return const LoginPage();
      },
    );
  }
}
