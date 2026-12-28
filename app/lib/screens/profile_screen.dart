import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';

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
    final name = (user?.displayName ?? '').trim();
    final email = (user?.email ?? '').trim();
    final photo = user?.photoURL ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'profile'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          KlwCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                InitialsAvatar(name: name.isEmpty ? 'KLW' : name, radius: 40, photoUrl: photo),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? t(code, 'profile') : name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(email, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    '${t(code, 'profileRole')}: ${t(code, role)}',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle(text: t(code, 'preferences')),
          KlwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const PillIcon(icon: Icons.translate_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t(code, 'language'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'en', label: Text(t(code, 'english'))),
                    ButtonSegment(value: 'ml', label: Text(t(code, 'malayalam'))),
                  ],
                  selected: {code},
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.primary,
                    selectedForegroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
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
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionTitle(text: t(code, 'aboutApp')),
          KlwCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PillIcon(icon: Icons.volunteer_activism_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t(code, 'appTitle'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 4),
                      Text(t(code, 'aboutAppText'), style: const TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
            ),
            onPressed: () async {
              await AuthService().signOut();
            },
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: Text(t(code, 'signOut')),
          ),
        ],
      ),
    );
  }
}
