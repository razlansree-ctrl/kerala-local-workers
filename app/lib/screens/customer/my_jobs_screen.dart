import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/job_request.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';
import 'job_detail_screen.dart';

class CustomerMyJobsScreen extends StatefulWidget {
  const CustomerMyJobsScreen({
    super.key,
    required this.uid,
    required this.languageCode,
    this.onPostJob,
  });
  final String uid;
  final String languageCode;
  final VoidCallback? onPostJob;

  @override
  State<CustomerMyJobsScreen> createState() => _CustomerMyJobsScreenState();
}

class _CustomerMyJobsScreenState extends State<CustomerMyJobsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final uid = widget.uid;
    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'myJobs'))),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('jobRequests')
            .where('customerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          final jobs = docs.map((d) => JobRequest.fromMap(d.id, d.data())).toList();
          jobs.sort((a, b) {
            final ad = a.createdAt;
            final bd = b.createdAt;
            if (ad == null && bd == null) return 0;
            if (ad == null) return 1;
            if (bd == null) return -1;
            return bd.compareTo(ad);
          });

          final visible = jobs.where((j) {
            switch (_filter) {
              case 'pending':
                return j.status == 'open';
              case 'accepted':
                return j.status == 'assigned';
              case 'completed':
                return j.status == 'completed';
              default:
                return true;
            }
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterTab(
                        label: '${t(code, 'all')} (${jobs.length})',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      _FilterTab(
                        label: t(code, 'pending'),
                        selected: _filter == 'pending',
                        onTap: () => setState(() => _filter = 'pending'),
                      ),
                      _FilterTab(
                        label: t(code, 'accepted'),
                        selected: _filter == 'accepted',
                        onTap: () => setState(() => _filter = 'accepted'),
                      ),
                      _FilterTab(
                        label: t(code, 'completed'),
                        selected: _filter == 'completed',
                        onTap: () => setState(() => _filter = 'completed'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: visible.isEmpty
                    ? PremiumEmptyState(
                        title: t(code, 'noJobsTitle'),
                        hint: t(code, 'noJobsHint'),
                        icon: Icons.work_off_rounded,
                        actionLabel: widget.onPostJob == null ? null : t(code, 'postJobTitle'),
                        onAction: widget.onPostJob,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: visible.length,
                        itemBuilder: (context, i) {
                          final j = visible[i];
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const PillIcon(icon: Icons.handyman_rounded),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            j.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.3),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            '${category?.name(code) ?? j.categoryId} • ${j.areaName}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusChip(status: j.status, languageCode: code),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        formatDateTime(j.createdAt, code),
                                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                                      ),
                                    ),
                                    Text(
                                      j.preferredTime.isEmpty ? t(code, 'jobDetails') : j.preferredTime,
                                      style: const TextStyle(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w700),
                                    ),
                                    const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.primary : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
