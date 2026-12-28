import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/job_request.dart';
import '../../models/job_response.dart';
import '../../models/review.dart';
import '../../services/job_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';

class CustomerJobDetailScreen extends StatefulWidget {
  const CustomerJobDetailScreen({super.key, required this.jobId, required this.uid, required this.languageCode});
  final String jobId;
  final String uid;
  final String languageCode;

  @override
  State<CustomerJobDetailScreen> createState() => _CustomerJobDetailScreenState();
}

class _CustomerJobDetailScreenState extends State<CustomerJobDetailScreen> {
  JobRequest? _job;
  List<JobResponse> _responses = [];
  Map<String, dynamic>? _private;
  bool _loading = true;
  String? _error;
  bool _submitting = false;
  Review? _existingReview;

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

      // responses
      final respSnap = await FirebaseFirestore.instance
          .collection('jobResponses')
          .where('jobRequestId', isEqualTo: widget.jobId)
          .where('customerId', isEqualTo: widget.uid)
          .get();
      final responses = respSnap.docs.map((d) => JobResponse.fromMap(d.id, d.data())).toList();
      responses.sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });

      // private if assigned
      Map<String, dynamic>? priv;
      if (job.chosenWorkerId.isNotEmpty) {
        try {
          final pDoc = await FirebaseFirestore.instance.collection('jobPrivate').doc(widget.jobId).get();
          if (pDoc.exists) priv = pDoc.data();
        } catch (_) {}
      }

      // existing review
      Review? rev;
      try {
        final rDoc = await FirebaseFirestore.instance.collection('reviews').doc(widget.jobId).get();
        if (rDoc.exists) rev = Review.fromMap(rDoc.id, rDoc.data()!);
      } catch (_) {}

      setState(() {
        _job = job;
        _responses = responses;
        _private = priv;
        _existingReview = rev;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _choose(String workerId) async {
    final code = widget.languageCode;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(code, 'chooseThisWorker')),
        content: Text(t(code, 'confirmChoose')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'chooseWorker'))),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _submitting = true);
    try {
      await JobService.chooseWorker(jobId: widget.jobId, chosenWorkerId: workerId);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _cancel() async {
    final code = widget.languageCode;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(code, 'cancelJob')),
        content: Text(t(code, 'confirmCancel')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'cancelJob'))),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _submitting = true);
    try {
      await JobService.cancelJob(jobId: widget.jobId);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitReview(int rating, String text) async {
    if (_job == null) return;
    setState(() => _submitting = true);
    try {
      await JobService.submitReview(
        jobId: widget.jobId,
        customerId: widget.uid,
        workerId: _job!.chosenWorkerId,
        rating: rating,
        text: text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(widget.languageCode, 'thankYouReview'))));
      }
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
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
                _InfoRow(icon: Icons.construction_rounded, label: t(code, 'profession'), value: category?.name(code) ?? job.categoryId),
                _InfoRow(icon: Icons.location_on_rounded, label: t(code, 'area'), value: job.areaName),
                _InfoRow(icon: Icons.schedule_rounded, label: t(code, 'preferredTime'), value: job.preferredTime),
                _InfoRow(icon: Icons.calendar_today_rounded, label: t(code, 'createdAtLabel'), value: formatDateTime(job.createdAt, code)),
              ],
            ),
          ),

          // Cancel button for open/assigned
          if (job.status == 'open' || job.status == 'assigned') ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
              onPressed: _submitting ? null : _cancel,
              icon: const Icon(Icons.cancel_rounded, size: 20),
              label: Text(t(code, 'cancelJob')),
            ),
          ],

          // Responses section for open jobs
          if (job.status == 'open') ...[
            const SizedBox(height: 22),
            SectionTitle(text: '${t(code, 'responses')} (${_responses.length})'),
            if (_responses.isEmpty)
              KlwCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                      child: const Icon(Icons.forum_rounded, color: AppColors.primary, size: 28),
                    ),
                    const SizedBox(height: 12),
                    Text(t(code, 'noResponsesTitle'), style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text(t(code, 'noResponsesHint'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
                  ],
                ),
              )
            else
              ..._responses.map((r) => _ResponseCard(
                    response: r,
                    languageCode: code,
                    onChoose: () => _choose(r.workerId),
                    submitting: _submitting,
                  )),
          ],

          // Assigned: show private info + complete (worker marks, but customer can see)
          if (job.status == 'assigned') ...[
            const SizedBox(height: 16),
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
                  if (_private != null) ...[
                    _InfoRow(icon: Icons.phone_rounded, label: t(code, 'customerPhone'), value: '${_private!['contactPhone'] ?? ''}'),
                    _InfoRow(
                      icon: Icons.location_on_rounded,
                      label: t(code, 'jobLocation'),
                      value: '${_private!['geoPoint']?.latitude ?? ''}, ${_private!['geoPoint']?.longitude ?? ''}',
                    ),
                  ] else
                    Text(t(code, 'loading')),
                ],
              ),
            ),
          ],

          // Completed: review
          if (job.status == 'completed') ...[
            const SizedBox(height: 16),
            if (_existingReview != null)
              KlwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t(code, 'reviewed'), style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Row(children: List.generate(5, (i) => Icon(i < _existingReview!.rating ? Icons.star_rounded : Icons.star_border_rounded, size: 22, color: AppColors.warning))),
                    if (_existingReview!.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_existingReview!.text),
                    ],
                  ],
                ),
              )
            else
              _ReviewForm(
                languageCode: code,
                submitting: _submitting,
                onSubmit: _submitReview,
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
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
            width: 110,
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

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({required this.response, required this.languageCode, required this.onChoose, required this.submitting});
  final JobResponse response;
  final String languageCode;
  final VoidCallback onChoose;
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    final code = languageCode;
    return KlwCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  response.action.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 12.5),
                ),
              ),
              const Spacer(),
              if (response.action == 'estimate')
                Text(
                  '₹${response.estimateAmount.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primary),
                ),
            ],
          ),
          if (response.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(response.message),
          ],
          if (response.action == 'accepted' && response.workerPhone.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.phone_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 5),
                Text('${t(code, 'workerPhone')}: ${response.workerPhone}', style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(onPressed: submitting ? null : onChoose, child: Text(t(code, 'chooseThisWorker'))),
        ],
      ),
    );
  }
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({required this.languageCode, required this.submitting, required this.onSubmit});
  final String languageCode;
  final bool submitting;
  final Future<void> Function(int rating, String text) onSubmit;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  int _rating = 5;
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    return KlwCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t(code, 'reviewTitle'), style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) => IconButton(
              icon: Icon(i < _rating ? Icons.star_rounded : Icons.star_border_rounded, color: AppColors.warning, size: 30),
              onPressed: () => setState(() => _rating = i + 1),
            )),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _text,
            maxLines: 3,
            decoration: InputDecoration(labelText: t(code, 'reviewText')),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: widget.submitting ? null : () => widget.onSubmit(_rating, _text.text.trim()),
            child: Text(widget.submitting ? t(code, 'loading') : t(code, 'submitReview')),
          ),
        ],
      ),
    );
  }
}
