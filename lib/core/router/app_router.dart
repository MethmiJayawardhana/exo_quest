import 'package:flutter/material.dart';
import '../../features/auth/views/auth_wrapper.dart';
import '../../features/auth/views/login_page.dart';
import '../../features/auth/views/signup_page.dart';
import '../../features/home/views/home_page.dart';
import '../../features/favourites/views/favourites_page.dart';
import '../../features/about/views/about_page.dart';
import '../../features/search/views/search_page.dart';

/// Central route registry — add new routes here, keep main.dart clean.
class AppRouter {
  AppRouter._();

  static const String auth       = '/auth';
  static const String home       = '/home';
  static const String favourites = '/favourites';
  static const String about      = '/about';
  static const String search     = '/search';
  static const String signup     = '/signup';
  static const String login      = '/login';

  static Map<String, WidgetBuilder> get routes => {
    auth:       (_) => const AuthWrapper(),
    home:       (_) => const HomePage(),
    favourites: (_) => const FavouritePage(),
    about:      (_) => const AboutPage(),
    search:     (_) => const SearchPage(),
    signup:     (_) => const SignupPage(),
    login:      (_) => const LoginPage(),
  };
}
