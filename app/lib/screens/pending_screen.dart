import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';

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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.border),
                boxShadow: const [BoxShadow(color: Color(0x141B6668), blurRadius: 24, offset: Offset(0, 12))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                    child: const Icon(Icons.hourglass_top_rounded, size: 46, color: AppColors.primary),
                  ),
                  const SizedBox(height: 20),
                  Text(t(code, 'pendingTitle'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Text(
                    t(code, 'pendingBody'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 15.5, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('workers').doc(uid).snapshots(),
                    builder: (context, snapshot) {
                      final data = snapshot.data?.data();
                      final current = data?['status'] as String? ?? status;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(color: AppColors.mintSoft, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(
                              '${t(code, 'statusLabel')}: ${t(code, current)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                            ),
                          ],
                        ),
                      );
                    },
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
