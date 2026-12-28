import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';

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
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _roleCard(code, 'customer', t(code, 'customerDesc')),
            const SizedBox(height: 12),
            _roleCard(code, 'worker', t(code, 'workerDesc')),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const Spacer(),
            FilledButton(
              onPressed: _busy ? null : _continue,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(t(code, 'continueText')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleCard(String code, String role, String desc) {
    final selected = _role == role;
    return Card(
      color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
      child: ListTile(
        title: Text(t(code, role)),
        subtitle: Text(desc),
        trailing: selected ? const Icon(Icons.check_circle) : null,
        onTap: _busy ? null : () => setState(() => _role = role),
      ),
    );
  }
}
