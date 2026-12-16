import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/theme/app_theme.dart';
import 'app_shell.dart';
import '../features/auth/login_screen.dart';

class OsswalApp extends StatelessWidget {
  const OsswalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Osswal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingScreen();
          }

          final user = authSnapshot.data;

          if (user == null) {
            return const LoginScreen();
          }

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const _LoadingScreen();
              }

              if (profileSnapshot.hasError || !profileSnapshot.hasData || !profileSnapshot.data!.exists) {
                return const LoginScreen();
              }

              final profile = profileSnapshot.data!.data();

              final registrationComplete = profile?['registrationComplete'] != false;

              final isActive = profile?['isActive'] != false;

              final role = profile?['role']?.toString() ?? '';

              if (!registrationComplete || !isActive) {
                return const LoginScreen();
              }

              if (role != 'admin' && role != 'employee') {
                return const LoginScreen();
              }

              return AppShell(
                key: ValueKey(user.uid),
                role: role,
              );
            },
          );
        },
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
