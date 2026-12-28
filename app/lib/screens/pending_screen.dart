import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';

class PendingScreen extends StatelessWidget {
  const PendingScreen({
    super.key,
    required this.uid,
    required this.status,
    required this.languageCode,
  });

  final String uid;
  final String status;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final code = languageCode;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.hourglass_top, size: 64),
              const SizedBox(height: 16),
              Text(t(code, 'pendingTitle'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(t(code, 'pendingBody'), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance.collection('workers').doc(uid).snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  final current = data?['status'] as String? ?? status;
                  return Text('Status: $current');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
