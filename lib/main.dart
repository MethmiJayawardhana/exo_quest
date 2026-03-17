import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'core/router/app_router.dart';
import 'features/loading/views/loading_page.dart';
import 'firebase_options.dart';

void main() async {
  // 1. Must be the very first line
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();

  // 2. Keep native splash visible while Firebase boots — prevents white flash
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // 3. Initialise Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 4. Hand off to Flutter — LoadingScreen appears seamlessly (both are white)
  FlutterNativeSplash.remove();

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ExoQuest',
      home: const LoadingScreen(),
      routes: AppRouter.routes,
    );
  }
}
