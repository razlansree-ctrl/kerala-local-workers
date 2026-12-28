import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'job_detail_screen.dart';
import '../shared/enquiries_screen.dart';
import '../shared/notifications_screen.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/app_notification.dart';
import '../../models/job_request.dart';
import '../../services/notification_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({
    super.key,
    required this.uid,
    required this.languageCode,
    required this.onTabChange,
  });

  final String uid;
  final String languageCode;
  final void Function(int index) onTabChange;

  @override
  Widget build(BuildContext context) {
    final code = languageCode;
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName ?? '').trim();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kerala Local Workers',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13.5, letterSpacing: 0.4),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        name.isEmpty ? t(code, 'home') : '${t(code, 'welcome')}, $name',
                        style: Theme.of(context).textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                StreamBuilder<List<AppNotification>>(
                  stream: NotificationService.inboxStream(uid),
                  builder: (context, snap) {
                    final unread = (snap.data ?? []).where((n) => !n.read).length;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.white,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NotificationsScreen(uid: uid, languageCode: code),
                            ),
                          ),
                          icon: const Icon(Icons.notifications_rounded),
                        ),
                        if (unread > 0)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.danger,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$unread',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(color: Color(0x33176B3A), blurRadius: 24, offset: Offset(0, 12)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t(code, 'welcomeCustomer'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.search_rounded, color: Colors.white, size: 26),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () => onTabChange(1),
                    icon: const Icon(Icons.people_alt_rounded, size: 20),
                    label: Text(t(code, 'browseWorkers')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SectionTitle(text: t(code, 'quickActions')),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _QuickAction(
                  icon: Icons.search_rounded,
                  label: t(code, 'searchWorkers'),
                  onTap: () => onTabChange(1),
                ),
                _QuickAction(
                  icon: Icons.add_task_rounded,
                  label: t(code, 'postJobTitle'),
                  onTap: () => onTabChange(2),
                ),
                _QuickAction(
                  icon: Icons.list_alt_rounded,
                  label: t(code, 'myJobs'),
                  onTap: () => onTabChange(3),
                ),
                _QuickAction(
                  icon: Icons.notifications_rounded,
                  label: t(code, 'notifications'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(uid: uid, languageCode: code),
                    ),
                  ),
                ),
                _QuickAction(
                  icon: Icons.message_rounded,
                  label: t(code, 'enquiries'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EnquiriesScreen(uid: uid, role: 'customer', languageCode: code),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionTitle(
              text: t(code, 'recentJobs'),
              actionLabel: t(code, 'viewAll'),
              onAction: () => onTabChange(3),
            ),
            const SizedBox(height: 4),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('jobRequests')
                  .where('customerId', isEqualTo: uid)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return KlwCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                          child: const Icon(Icons.work_off_rounded, color: AppColors.primary, size: 30),
                        ),
                        const SizedBox(height: 14),
                        Text(t(code, 'noJobsTitle'), style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          t(code, 'noJobsHint'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => onTabChange(2),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(t(code, 'postFirstJob')),
                        ),
                      ],
                    ),
                  );
                }
                final jobs = docs.map((d) => JobRequest.fromMap(d.id, d.data())).toList();
                jobs.sort((a, b) {
                  final ad = a.createdAt;
                  final bd = b.createdAt;
                  if (ad == null && bd == null) return 0;
                  if (ad == null) return 1;
                  if (bd == null) return -1;
                  return bd.compareTo(ad);
                });
                return Column(
                  children: jobs.take(4).map((j) {
                    final category = ReferenceService.categoryById(j.categoryId);
                    return KlwCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CustomerJobDetailScreen(jobId: j.id, uid: uid, languageCode: code),
                        ),
                      ),
                      child: Row(
                        children: [
                          const PillIcon(icon: Icons.handyman_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  j.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${category?.name(code) ?? j.categoryId} • ${j.areaName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusChip(status: j.status, languageCode: code),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return KlwCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }
}
