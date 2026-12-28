import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../widgets/common.dart';
import 'shared/enquiries_screen.dart';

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
          Center(
            child: Column(
              children: [
                InitialsAvatar(name: name.isEmpty ? 'KLW' : name, radius: 44, photoUrl: photo),
                const SizedBox(height: 12),
                Text(
                  name.isEmpty ? t(code, 'profile') : name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(email, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    t(code, role),
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          KlwCard(
            padding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const PillIcon(icon: Icons.translate_rounded, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                t(code, 'language'),
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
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
                  const Divider(),
                  _MenuRow(
                    icon: Icons.message_rounded,
                    label: t(code, 'enquiries'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EnquiriesScreen(uid: uid, role: role, languageCode: code),
                      ),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const PillIcon(icon: Icons.volunteer_activism_rounded, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t(code, 'aboutApp'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                              const SizedBox(height: 4),
                              Text(t(code, 'aboutAppText'), style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, height: 1.4)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  _MenuRow(
                    icon: Icons.logout_rounded,
                    label: t(code, 'signOut'),
                    color: AppColors.danger,
                    onTap: () async {
                      await AuthService().signOut();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (color ?? AppColors.primary).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color ?? AppColors.primary, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: color ?? AppColors.textDark),
                ),
              ),
              if (color == null) const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
