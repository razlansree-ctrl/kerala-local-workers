import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/strings.dart';
import '../services/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    required this.uid,
    required this.role,
    required this.languageCode,
  });

  final String uid;
  final String role;
  final String languageCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = languageCode;
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'profile'))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${t(code, 'name')}: ${user?.displayName ?? ''}'),
            const SizedBox(height: 8),
            Text('${t(code, 'email')}: ${user?.email ?? ''}'),
            const SizedBox(height: 8),
            Text('Role: $role'),
            const SizedBox(height: 24),
            Text(t(code, 'language')),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'en', label: Text(t(code, 'english'))),
                ButtonSegment(value: 'ml', label: Text(t(code, 'malayalam'))),
              ],
              selected: {code},
              onSelectionChanged: (values) async {
                final selected = values.first;
                ref.read(languageProvider.notifier).state = selected;
                await saveLanguage(selected);
                await FirebaseFirestore.instance.collection('users').doc(uid).update({
                  'language': selected,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
              },
            ),
            const Spacer(),
            FilledButton(
              onPressed: () async {
                await AuthService().signOut();
              },
              child: Text(t(code, 'signOut')),
            ),
          ],
        ),
      ),
    );
  }
}
