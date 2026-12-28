import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import 'customer_shell.dart';
import 'pending_screen.dart';
import 'profile_screen.dart';
import 'role_select_screen.dart';
import 'sign_in_screen.dart';
import 'worker_onboarding_screen.dart';
import 'worker_shell.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key, required this.languageCode});

  final String languageCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = FirebaseAuth.instance;
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loading(languageCode);
        }
        final user = snapshot.data;
        if (user == null) {
          return SignInScreen(languageCode: languageCode);
        }
        return _UserLoader(uid: user.uid, languageCode: languageCode);
      },
    );
  }

  Widget _loading(String code) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.handyman_rounded, size: 52, color: AppColors.primary),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(t(code, 'loading'), style: const TextStyle(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _UserLoader extends StatefulWidget {
  const _UserLoader({required this.uid, required this.languageCode});

  final String uid;
  final String languageCode;

  @override
  State<_UserLoader> createState() => _UserLoaderState();
}

class _UserLoaderState extends State<_UserLoader> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t(widget.languageCode, 'errorGeneric'), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(snapshot.error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ),
          );
        }
        final doc = snapshot.data;
        if (doc == null || !doc.exists) {
          return RoleSelectScreen(
            uid: widget.uid,
            languageCode: widget.languageCode,
            onCompleted: () => setState(() {}),
          );
        }
        final data = doc.data() ?? <String, dynamic>{};
        final role = data['role'] as String? ?? '';
        if (role == 'customer') {
          return CustomerShell(uid: widget.uid, languageCode: widget.languageCode);
        }
        if (role == 'worker') {
          return _WorkerLoader(uid: widget.uid, languageCode: widget.languageCode);
        }
        return RoleSelectScreen(
          uid: widget.uid,
          languageCode: widget.languageCode,
          onCompleted: () => setState(() {}),
        );
      },
    );
  }
}

class _WorkerLoader extends StatelessWidget {
  const _WorkerLoader({required this.uid, required this.languageCode});

  final String uid;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('workers').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final doc = snapshot.data;
        if (doc == null || !doc.exists) {
          return WorkerOnboardingScreen(uid: uid, languageCode: languageCode);
        }
        final data = doc.data() ?? <String, dynamic>{};
        final status = data['status'] as String? ?? 'pending';
        if (status == 'approved') {
          return WorkerShell(uid: uid, languageCode: languageCode);
        }
        return PendingScreen(uid: uid, status: status, languageCode: languageCode);
      },
    );
  }
}
