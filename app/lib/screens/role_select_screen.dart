import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key, required this.uid, required this.languageCode});

  final String uid;
  final String languageCode;

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  String _role = 'customer';
  bool _busy = false;

  Future<void> _continue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).set({
        'role': _role,
        'name': (user.displayName == null || user.displayName!.isEmpty)
            ? 'User'
            : user.displayName,
        'email': user.email ?? '',
        'phone': '',
        'language': widget.languageCode,
        'blocked': false,
        'photoUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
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
            const Spacer(),
            FilledButton(
              onPressed: _busy ? null : _continue,
              child: Text(t(code, 'continueText')),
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
        onTap: () => setState(() => _role = role),
      ),
    );
  }
}
