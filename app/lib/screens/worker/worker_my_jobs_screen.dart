import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../widgets/common.dart';
import '../../models/job_request.dart';
import '../../services/job_service.dart';
import '../../services/reference_service.dart';

class WorkerMyJobsScreen extends StatefulWidget {
  const WorkerMyJobsScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<WorkerMyJobsScreen> createState() => _WorkerMyJobsScreenState();
}

class _WorkerMyJobsScreenState extends State<WorkerMyJobsScreen> {
  List<JobRequest> _jobs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ReferenceService.load();
      final snap = await FirebaseFirestore.instance
          .collection('jobRequests')
          .where('chosenWorkerId', isEqualTo: widget.uid)
          .get();
      final jobs = snap.docs.map((d) => JobRequest.fromMap(d.id, d.data())).toList();
      jobs.sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });
      setState(() {
        _jobs = jobs;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _complete(String jobId) async {
    final code = widget.languageCode;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(code, 'markComplete')),
        content: Text(t(code, 'confirmComplete')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'markComplete'))),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _loading = true);
    try {
      await JobService.completeJob(jobId: jobId);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loading) return Scaffold(body: const Center(child: CircularProgressIndicator()));
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'workerMyJobs'))), body: Center(child: Text(_error!)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'workerMyJobs'))),
      body: _jobs.isEmpty
          ? Center(child: Text(t(code, 'noAssignedJobs')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                itemCount: _jobs.length,
                itemBuilder: (context, i) {
                  final job = _jobs[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: ListTile(
                      title: Text(job.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${t(code, job.status)} • ${job.areaName}'),
                      trailing: job.status == 'assigned'
                          ? FilledButton(
                              onPressed: () => _complete(job.id),
                              child: Text(t(code, 'markComplete')),
                            )
                          : null,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorkerJobDetailScreen(jobId: job.id, uid: widget.uid, languageCode: code),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class WorkerJobDetailScreen extends StatefulWidget {
  const WorkerJobDetailScreen({super.key, required this.jobId, required this.uid, required this.languageCode});
  final String jobId;
  final String uid;
  final String languageCode;

  @override
  State<WorkerJobDetailScreen> createState() => _WorkerJobDetailScreenState();
}

class _WorkerJobDetailScreenState extends State<WorkerJobDetailScreen> {
  JobRequest? _job;
  Map<String, dynamic>? _private;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await ReferenceService.load();
      final jobDoc = await FirebaseFirestore.instance.collection('jobRequests').doc(widget.jobId).get();
      if (!jobDoc.exists) {
        setState(() {
          _error = t(widget.languageCode, 'jobNotFound');
          _loading = false;
        });
        return;
      }
      final job = JobRequest.fromMap(jobDoc.id, jobDoc.data()!);
      Map<String, dynamic>? priv;
      try {
        final pDoc = await FirebaseFirestore.instance.collection('jobPrivate').doc(widget.jobId).get();
        if (pDoc.exists) priv = pDoc.data();
      } catch (_) {}
      setState(() {
        _job = job;
        _private = priv;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _complete() async {
    setState(() => _loading = true);
    try {
      await JobService.completeJob(jobId: widget.jobId);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loading) return Scaffold(body: const Center(child: CircularProgressIndicator()));
    if (_error != null || _job == null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'jobDetails'))), body: Center(child: Text(_error ?? '')));
    }
    final job = _job!;
    final category = ReferenceService.categoryById(job.categoryId);

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'jobDetails'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(job.description, style: Theme.of(context).textTheme.titleMedium)),
                      StatusChip(status: job.status, languageCode: code),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${t(code, 'profession')}: ${category?.name(code) ?? job.categoryId}'),
                  Text('${t(code, 'area')}: ${job.areaName}'),
                  Text('${t(code, 'preferredTime')}: ${job.preferredTime}'),
                ],
              ),
            ),
          ),
          if (_private != null) ...[
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t(code, 'customerDetails'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('${t(code, 'customerPhone')}: ${_private!['contactPhone'] ?? ''}'),
                    Text('${t(code, 'jobLocation')}: ${_private!['geoPoint']?.latitude ?? ''}, ${_private!['geoPoint']?.longitude ?? ''}'),
                  ],
                ),
              ),
            ),
          ],
          if (job.status == 'assigned') ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _complete,
              icon: const Icon(Icons.check),
              label: Text(t(code, 'markComplete')),
            ),
          ],
        ],
      ),
    );
  }
}