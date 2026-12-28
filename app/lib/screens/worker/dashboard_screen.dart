import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/strings.dart';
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
    if (_loading) return Scaffold(body: const Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: Text(t(code, 'workerDashboard')),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NotificationsScreen(uid: widget.uid, languageCode: code)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              title: Text(t(code, 'availabilityToggle')),
              value: _available,
              onChanged: _toggle,
            ),
          ),
          const SizedBox(height: 16),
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
                  Expanded(child: _StatCard(label: t(code, 'assignedJobs'), value: '$assigned')),
                  const SizedBox(width: 12),
                  Expanded(child: _StatCard(label: t(code, 'completedJobs'), value: '$completed')),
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
              return _StatCard(label: t(code, 'enquiriesReceived'), value: '$count');
            },
          ),
          const SizedBox(height: 24),
          Text(t(code, 'welcomeWorker'), style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}