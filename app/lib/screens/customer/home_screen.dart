import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'job_detail_screen.dart';
import 'worker_profile_screen.dart';
import '../shared/notifications_screen.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/app_notification.dart';
import '../../models/job_request.dart';
import '../../models/worker_profile.dart';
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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _HomeHeader(uid: uid, code: code),
            const SizedBox(height: 14),
            _HeroBanner(code: code),
            const SizedBox(height: 12),
            _SearchBar(code: code, onTap: () => onTabChange(1)),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.search_rounded,
                    label: t(code, 'searchWorkers'),
                    onTap: () => onTabChange(1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.add_task_rounded,
                    label: t(code, 'postJobTitle'),
                    onTap: () => onTabChange(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.assignment_rounded,
                    label: t(code, 'myJobs'),
                    onTap: () => onTabChange(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.notifications_rounded,
                    label: t(code, 'notifications'),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NotificationsScreen(uid: uid, languageCode: code),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionTitle(
              text: t(code, 'nearbyWorkers'),
              actionLabel: t(code, 'seeAll'),
              onAction: () => onTabChange(1),
            ),
            const SizedBox(height: 4),
            _NearbyWorkers(uid: uid, code: code),
            const SizedBox(height: 16),
            SectionTitle(
              text: t(code, 'recentActivity'),
              actionLabel: t(code, 'viewAll'),
              onAction: () => onTabChange(3),
            ),
            const SizedBox(height: 4),
            _RecentActivity(uid: uid, code: code, onTabChange: onTabChange),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.uid, required this.code});
  final String uid;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.home_repair_service_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'KLW',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 21, letterSpacing: 0.6, height: 1.1),
              ),
              const Text(
                'Kerala Local Workers',
                style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 11.5),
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
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF23945A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x33176B3A), blurRadius: 22, offset: Offset(0, 10)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t(code, 'welcomeBack'),
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 6),
                Text(
                  t(code, 'heroSubtitle'),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: const Icon(Icons.engineering_rounded, color: Colors.white, size: 36),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.code, required this.onTap});
  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(color: Color(0x0A176B3A), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t(code, 'searchWorkersHint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NearbyWorkers extends StatelessWidget {
  const _NearbyWorkers({required this.uid, required this.code});
  final String uid;
  final String code;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('workers')
          .where('status', isEqualTo: 'approved')
          .where('availability', isEqualTo: 'available')
          .limit(3)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))),
          );
        }
        if (snap.hasError) {
          return KlwCard(
            child: Text(t(code, 'noNearbyWorkers'), style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5)),
          );
        }
        final workers = (snap.data?.docs ?? []).map((d) => WorkerProfile.fromMap(d.id, d.data())).toList();
        if (workers.isEmpty) {
          return KlwCard(
            child: Row(
              children: [
                const PillIcon(icon: Icons.people_outline_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t(code, 'noNearbyWorkers'),
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5),
                  ),
                ),
              ],
            ),
          );
        }
        return Column(
          children: workers.map((w) {
            final category = ReferenceService.categoryById(w.professionId);
            final locality = ReferenceService.localityById(w.localityId);
            final district = ReferenceService.districtById(w.districtId);
            final place = [
              if (locality != null) locality.name(code),
              if (district != null) district.name(code),
            ].join(', ');
            void open() => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkerProfileScreen(workerId: w.id, uid: uid, languageCode: code),
                  ),
                );
            return KlwCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              onTap: open,
              child: Row(
                children: [
                  InitialsAvatar(name: w.fullName, radius: 27, photoUrl: w.photoUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category?.name(code) ?? w.professionId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        if (place.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on_rounded, size: 14, color: AppColors.textMuted),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  place,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      OnlineChip(text: t(code, 'online')),
                      const SizedBox(height: 10),
                      Material(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: open,
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.uid, required this.code, required this.onTabChange});
  final String uid;
  final String code;
  final void Function(int index) onTabChange;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                  const PillIcon(icon: Icons.campaign_rounded),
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, height: 1.2),
          ),
        ],
      ),
    );
  }
}
