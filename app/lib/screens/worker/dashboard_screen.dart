import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../shared/notifications_screen.dart';
import '../../models/job_request.dart';
import '../../services/reference_service.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  bool _available = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await ReferenceService.load();
    final doc = await FirebaseFirestore.instance.collection('workers').doc(widget.uid).get();
    final data = doc.data();
    setState(() {
      _available = (data?['availability'] ?? 'available') == 'available';
      _loading = false;
    });
  }

  Future<void> _toggle(bool value) async {
    setState(() => _available = value);
    await FirebaseFirestore.instance.collection('workers').doc(widget.uid).update({
      'availability': value ? 'available' : 'busy',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: Text(t(code, 'workerDashboard')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
              ),
              icon: const Icon(Icons.notifications_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NotificationsScreen(uid: widget.uid, languageCode: code)),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: Color(0x331B6668), blurRadius: 22, offset: Offset(0, 10)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    _available ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t(code, 'availabilityToggle'),
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _available ? t(code, 'available') : t(code, 'busy'),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _available,
                  onChanged: _toggle,
                  activeColor: AppColors.primary,
                  activeTrackColor: Colors.white,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('jobRequests')
                .where('chosenWorkerId', isEqualTo: widget.uid)
                .snapshots(),
            builder: (context, snap) {
              final jobs = (snap.data?.docs ?? []).map((d) => JobRequest.fromMap(d.id, d.data())).toList();
              final assigned = jobs.where((j) => j.status == 'assigned').length;
              final completed = jobs.where((j) => j.status == 'completed').length;
              return Row(
                children: [
                  Expanded(child: _StatCard(icon: Icons.assignment_rounded, label: t(code, 'assignedJobs'), value: '$assigned')),
                  const SizedBox(width: 12),
                  Expanded(child: _StatCard(icon: Icons.task_alt_rounded, label: t(code, 'completedJobs'), value: '$completed')),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('enquiries')
                .where('workerId', isEqualTo: widget.uid)
                .snapshots(),
            builder: (context, snap) {
              final count = snap.data?.docs.length ?? 0;
              return _StatCard(
                icon: Icons.mark_chat_unread_rounded,
                label: t(code, 'enquiriesReceived'),
                value: '$count',
                horizontal: true,
              );
            },
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                  child: const Icon(Icons.emoji_people_rounded, color: AppColors.primary, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    t(code, 'welcomeWorker'),
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.horizontal = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    if (horizontal) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: const [BoxShadow(color: Color(0x141B6668), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: AppColors.primary, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.primary)),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x141B6668), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primary)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 13.5)),
        ],
      ),
    );
  }
}
