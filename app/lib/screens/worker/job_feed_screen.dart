import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/job_request.dart';
import '../../services/job_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';

class WorkerJobFeedScreen extends StatefulWidget {
  const WorkerJobFeedScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<WorkerJobFeedScreen> createState() => _WorkerJobFeedScreenState();
}

class _WorkerJobFeedScreenState extends State<WorkerJobFeedScreen> {
  List<JobRequest> _jobs = [];
  bool _loading = true;
  String? _error;
  Set<String> _blockedCustomers = {};
  Set<String> _respondedJobIds = {};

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
      final blocked = await JobService.blockedIds(widget.uid);
      _blockedCustomers = blocked.toSet();

      final snap = await FirebaseFirestore.instance
          .collection('jobRequests')
          .where('status', isEqualTo: 'open')
          .limit(50)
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

      // filter blocked customers
      final filtered = jobs.where((j) => !_blockedCustomers.contains(j.customerId)).toList();

      // which jobs already responded
      final respSnap = await FirebaseFirestore.instance
          .collection('jobResponses')
          .where('workerId', isEqualTo: widget.uid)
          .get();
      _respondedJobIds = respSnap.docs.map((d) => (d.data()['jobRequestId'] ?? '').toString()).toSet();

      setState(() {
        _jobs = filtered;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _respond(JobRequest job) async {
    final code = widget.languageCode;
    String action = 'accepted';
    final amountCtrl = TextEditingController(text: '0');
    final messageCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: Text(t(code, 'respondToJob')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'accepted', label: Text(t(code, 'accept'))),
                    ButtonSegment(value: 'estimate', label: Text(t(code, 'estimate'))),
                    ButtonSegment(value: 'declined', label: Text(t(code, 'decline'))),
                  ],
                  selected: {action},
                  onSelectionChanged: (v) => setSt(() => action = v.first),
                ),
                const SizedBox(height: 14),
                if (action == 'estimate')
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: t(code, 'estimateAmount')),
                  ),
                if (action == 'accepted')
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(labelText: t(code, 'contactPhone')),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: messageCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: t(code, 'message')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'send'))),
          ],
        ),
      ),
    );

    if (result != true) return;

    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final message = messageCtrl.text.trim();
    final phone = phoneCtrl.text.trim();

    if (action == 'accepted' && phone.length < 6) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(code, 'contactPhone'))));
      return;
    }
    if (action == 'estimate' && amount <= 0) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(code, 'estimateAmount'))));
      return;
    }

    setState(() => _loading = true);
    try {
      await JobService.respondToJob(
        jobId: job.id,
        workerId: widget.uid,
        customerId: job.customerId,
        action: action,
        estimateAmount: amount,
        message: message,
        workerPhone: phone,
      );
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
      return Scaffold(appBar: AppBar(title: Text(t(code, 'jobFeed'))), body: Center(child: Text(_error!)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'jobFeed'))),
      body: _jobs.isEmpty
          ? PremiumEmptyState(
              title: t(code, 'noOpenJobsTitle'),
              hint: t(code, 'noOpenJobsHint'),
              icon: Icons.work_outline_rounded,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _jobs.length,
                itemBuilder: (context, i) {
                  final job = _jobs[i];
                  final category = ReferenceService.categoryById(job.categoryId);
                  final already = _respondedJobIds.contains(job.id);
                  return KlwCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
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
                                    job.description,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.3),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${category?.name(code) ?? job.categoryId} • ${job.areaName}',
                                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            if (already)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                                child: const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${t(code, 'preferredTime')}: ${job.preferredTime.isEmpty ? '-' : job.preferredTime}',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _respond(job),
                          icon: const Icon(Icons.reply_rounded, size: 19),
                          label: Text(t(code, 'respond')),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
