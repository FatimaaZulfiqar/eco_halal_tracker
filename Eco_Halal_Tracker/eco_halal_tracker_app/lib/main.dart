import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  Object? firebaseError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (error) {
    firebaseError = error;
  }

  runApp(
    EcoHalalTrackerApp(
      firebaseReady: firebaseReady,
      firebaseError: firebaseError,
    ),
  );
}

class EcoHalalTrackerApp extends StatelessWidget {
  const EcoHalalTrackerApp({
    super.key,
    required this.firebaseReady,
    this.firebaseError,
  });

  final bool firebaseReady;
  final Object? firebaseError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Eco-Halal Tracker',
      theme: AppTheme.light(),
      home: AuthGate(
        firebaseReady: firebaseReady,
        firebaseError: firebaseError,
      ),
    );
  }
}
