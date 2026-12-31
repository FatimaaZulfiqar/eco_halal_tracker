import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../app_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.firebaseReady,
    this.firebaseError,
  });

  final bool firebaseReady;
  final Object? firebaseError;

  @override
  Widget build(BuildContext context) {
    if (!firebaseReady) {
      return FirebaseSetupScreen(
        error: firebaseError,
        onPreviewPressed: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => const AppShell(user: null),
            ),
          );
        },
      );
    }

    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return _SignedInApp(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

class _SignedInApp extends StatefulWidget {
  const _SignedInApp({super.key, required this.user});

  final User user;

  @override
  State<_SignedInApp> createState() => _SignedInAppState();
}

class _SignedInAppState extends State<_SignedInApp> {
  late final _profile = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.user.uid)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final data = snapshot.data?.data();
        if (data?['removed'] == true) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Your app profile has been removed.'),
                  TextButton(
                    onPressed: AuthService().signOut,
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          );
        }
        final name = data?['name'];
        return AppShell(
            user: widget.user, profileName: name is String ? name : null);
      },
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({
    super.key,
    this.error,
    required this.onPreviewPressed,
  });

  final Object? error;
  final VoidCallback onPreviewPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.cloud_off,
                      size: 38,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Firebase setup needed',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Chrome/web preview needs Firebase web options. Android needs google-services.json. You can still preview the app UI in demo mode.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _SetupStep(
                    icon: Icons.android,
                    title: 'For Android',
                    detail:
                        'Put google-services.json in android/app and enable Email/Password Authentication in Firebase.',
                  ),
                  const SizedBox(height: 10),
                  const _SetupStep(
                    icon: Icons.language,
                    title: 'For Chrome preview',
                    detail:
                        'Run flutterfire configure to generate firebase_options.dart, then initialize Firebase with those options.',
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 14),
                    ExpansionTile(
                      collapsedIconColor: Colors.white70,
                      iconColor: Colors.white,
                      tilePadding: EdgeInsets.zero,
                      title: const Text(
                        'Technical details',
                        style: TextStyle(color: Colors.white70),
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            error.toString(),
                            style: const TextStyle(color: Colors.white54),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onPreviewPressed,
                    icon: const Icon(Icons.remove_red_eye_outlined),
                    label: const Text('Preview app without Firebase'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: const TextStyle(color: Colors.white70, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
