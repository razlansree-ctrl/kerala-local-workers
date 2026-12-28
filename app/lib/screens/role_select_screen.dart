import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({
    super.key,
    required this.uid,
    required this.languageCode,
    this.onCompleted,
  });

  final String uid;
  final String languageCode;
  final VoidCallback? onCompleted;

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  String _role = 'customer';
  bool _busy = false;
  String? _error;

  Future<void> _continue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ref = FirebaseFirestore.instance.collection('users').doc(widget.uid);
      final snap = await ref.get();
      if (snap.exists) {
        // Already has an account document; let the auth gate route by role.
        if (mounted) widget.onCompleted?.call();
        return;
      }
      final email = (user.email == null || user.email!.trim().isEmpty)
          ? 'unknown@klw.local'
          : user.email!.trim();
      final name = (user.displayName == null || user.displayName!.trim().isEmpty)
          ? 'User'
          : user.displayName!.trim();
      await ref.set({
        'role': _role,
        'name': name,
        'email': email,
        'phone': '',
        'language': widget.languageCode,
        'blocked': false,
        'photoUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) widget.onCompleted?.call();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'chooseRole'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(code, 'chooseRole'),
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t(code, 'tagline'),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _roleCard(code, 'customer', Icons.shopping_bag_rounded, t(code, 'customerDesc')),
            const SizedBox(height: 12),
            _roleCard(code, 'worker', Icons.handyman_rounded, t(code, 'workerDesc')),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _continue,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(t(code, 'continueText')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleCard(String code, String role, IconData icon, String desc) {
    final selected = _role == role;
    return KlwCard(
      onTap: _busy ? null : () => setState(() => _role = role),
      padding: const EdgeInsets.all(16),
      color: selected ? AppColors.mintSoft : AppColors.white,
      borderColor: selected ? AppColors.primary : AppColors.border,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.mint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: selected ? Colors.white : AppColors.primary, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(code, role), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(desc, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: selected ? AppColors.primary : AppColors.textMuted,
            size: 24,
          ),
        ],
      ),
    );
  }
}
