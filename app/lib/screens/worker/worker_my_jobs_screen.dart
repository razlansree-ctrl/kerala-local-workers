import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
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
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'workerMyJobs'))), body: Center(child: Text(_error!)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'workerMyJobs'))),
      body: _jobs.isEmpty
          ? PremiumEmptyState(
              title: t(code, 'noAssignedJobsTitle'),
              hint: t(code, 'noAssignedJobsHint'),
              icon: Icons.assignment_outlined,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _jobs.length,
                itemBuilder: (context, i) {
                  final job = _jobs[i];
                  return KlwCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkerJobDetailScreen(jobId: job.id, uid: widget.uid, languageCode: code),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const PillIcon(icon: Icons.handyman_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.3),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${t(code, job.status)} • ${job.areaName}',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                              if (job.status == 'assigned') ...[
                                const SizedBox(height: 10),
                                FilledButton.icon(
                                  onPressed: () => _complete(job.id),
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                  label: Text(t(code, 'markComplete')),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                      ],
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
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null || _job == null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'jobDetails'))), body: Center(child: Text(_error ?? '')));
    }
    final job = _job!;
    final category = ReferenceService.categoryById(job.categoryId);

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'jobDetails'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          KlwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PillIcon(icon: Icons.handyman_rounded, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(job.description, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.3)),
                          const SizedBox(height: 6),
                          StatusChip(status: job.status, languageCode: code),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                _DetailRow(icon: Icons.construction_rounded, label: t(code, 'profession'), value: category?.name(code) ?? job.categoryId),
                _DetailRow(icon: Icons.location_on_rounded, label: t(code, 'area'), value: job.areaName),
                _DetailRow(icon: Icons.schedule_rounded, label: t(code, 'preferredTime'), value: job.preferredTime),
              ],
            ),
          ),
          if (_private != null) ...[
            const SizedBox(height: 14),
            KlwCard(
              color: AppColors.mintSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(t(code, 'customerDetails'), style: Theme.of(context).textTheme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _DetailRow(icon: Icons.phone_rounded, label: t(code, 'customerPhone'), value: '${_private!['contactPhone'] ?? ''}'),
                  _DetailRow(
                    icon: Icons.location_on_rounded,
                    label: t(code, 'jobLocation'),
                    value: '${_private!['geoPoint']?.latitude ?? ''}, ${_private!['geoPoint']?.longitude ?? ''}',
                  ),
                ],
              ),
            ),
          ],
          if (job.status == 'assigned') ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _complete,
              icon: const Icon(Icons.check_circle_rounded, size: 20),
              label: Text(t(code, 'markComplete')),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 9),
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
