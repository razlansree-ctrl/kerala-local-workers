import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'job_detail_screen.dart';
import '../shared/enquiries_screen.dart';
import '../shared/notifications_screen.dart';

import '../../core/strings.dart';
import '../../models/job_request.dart';
import '../../services/notification_service.dart';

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
      appBar: AppBar(title: Text(t(code, 'home'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(t(code, 'welcomeCustomer'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.search,
                  label: t(code, 'searchWorkers'),
                  onTap: () => onTabChange(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.add_task,
                  label: t(code, 'postJobTitle'),
                  onTap: () => onTabChange(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.list_alt,
                  label: t(code, 'myJobs'),
                  onTap: () => onTabChange(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  icon: Icons.notifications,
                  label: t(code, 'notifications'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(uid: widget.uid, languageCode: code),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.message,
                  label: t(code, 'enquiries'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EnquiriesScreen(uid: widget.uid, role: 'customer', languageCode: code),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(t(code, 'myJobs'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('jobRequests')
                .where('customerId', isEqualTo: uid)
                .snapshots(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(t(code, 'noJobs'), style: const TextStyle(color: Colors.grey)),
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
                children: jobs.take(5).map((j) => Card(
                  child: ListTile(
                    title: Text(j.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${t(code, j.status)} • ${j.areaName}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CustomerJobDetailScreen(jobId: j.id, uid: uid, languageCode: code),
                      ),
                    ),
                  ),
                )).toList(),
              );
            },
          ),
        ],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.onPrimaryContainer),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer)),
          ],
        ),
      ),
    );
  }
}
