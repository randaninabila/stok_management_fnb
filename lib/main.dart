
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'utils/app_theme.dart';

import 'screens/splash/splash_screen.dart';
import 'screens/auth/register_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const NuTrackApp());
}

class NuTrackApp extends StatelessWidget {
  const NuTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NuTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      home: const SplashScreen(),

      routes: {
        '/register': (context) => const RegisterPage(),
      },
    );
  }
}
