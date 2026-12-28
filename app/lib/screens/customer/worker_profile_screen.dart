import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../models/reference_data.dart';
import '../../models/review.dart';
import '../../models/worker_profile.dart';
import '../../services/job_service.dart';
import '../../services/limits_service.dart';
import '../../services/reference_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/common.dart';

class WorkerProfileScreen extends StatefulWidget {
  const WorkerProfileScreen({super.key, required this.workerId, required this.uid, required this.languageCode});
  final String workerId;
  final String uid;
  final String languageCode;

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  WorkerProfile? _worker;
  bool _loading = true;
  String? _error;
  List<Review> _reviews = [];
  bool _isBlocked = false;
  String? _blockDocId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await ReferenceService.load();
      final doc = await FirebaseFirestore.instance.collection('workers').doc(widget.workerId).get();
      if (!doc.exists) {
        setState(() {
          _error = t(widget.languageCode, 'workerNotFound');
          _loading = false;
        });
        return;
      }
      final w = WorkerProfile.fromMap(doc.id, doc.data()!);
      final revSnap = await FirebaseFirestore.instance
          .collection('reviews')
          .where('workerId', isEqualTo: widget.workerId)
          .get();
      final reviews = revSnap.docs.map((d) => Review.fromMap(d.id, d.data())).toList();
      reviews.sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });

      final blockMap = await JobService.blockDocIds(widget.uid);
      setState(() {
        _worker = w;
        _reviews = reviews;
        _isBlocked = blockMap.containsKey(widget.workerId);
        _blockDocId = blockMap[widget.workerId];
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggleBlock() async {
    final code = widget.languageCode;
    if (_isBlocked) {
      if (_blockDocId != null) {
        await JobService.unblockUser(_blockDocId!);
      }
      setState(() {
        _isBlocked = false;
        _blockDocId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(code, 'unblockUser'))));
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t(code, 'blockUser')),
          content: Text(t(code, 'blockConfirm')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'blockUser'))),
          ],
        ),
      );
      if (confirm == true) {
        await JobService.blockUser(blockerId: widget.uid, blockedId: widget.workerId);
        final map = await JobService.blockDocIds(widget.uid);
        setState(() {
          _isBlocked = true;
          _blockDocId = map[widget.workerId];
        });
      }
    }
  }

  Future<void> _sendEnquiry() async {
    final code = widget.languageCode;
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(code, 'sendEnquiryTo')),
        content: TextField(
          controller: controller,
          maxLines: 4,
          decoration: InputDecoration(labelText: t(code, 'enquiryMessage')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(code, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: Text(t(code, 'send'))),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    // daily limit
    final today = await LimitsService.enquiriesCreatedToday(widget.uid);
    if (today >= LimitsService.maxEnquiriesPerDay) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(code, 'limitReached'))));
      }
      return;
    }
    try {
      await JobService.createEnquiry(customerId: widget.uid, workerId: widget.workerId, message: result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(code, 'enquirySent'))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loading) return Scaffold(body: const Center(child: CircularProgressIndicator()));
    if (_error != null || _worker == null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'workerProfile'))), body: Center(child: Text(_error ?? '')));
    }
    final w = _worker!;
    final category = ReferenceService.categoryById(w.professionId);
    final locality = ReferenceService.localityById(w.localityId);
    final district = ReferenceService.districtById(w.districtId);

    final avgRating = _reviews.isEmpty
        ? 0.0
        : _reviews.map((r) => r.rating).reduce((a, b) => a + b) / _reviews.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(t(code, 'workerProfile')),
        actions: [
          IconButton(
            icon: Icon(_isBlocked ? Icons.block : Icons.block_outlined),
            onPressed: _toggleBlock,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              InitialsAvatar(name: w.fullName, radius: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(w.fullName, style: Theme.of(context).textTheme.titleLarge),
                    Text(category?.name(code) ?? w.professionId),
                    if (w.verified) Row(children: [const Icon(Icons.verified, color: Colors.green, size: 16), const SizedBox(width: 4), Text(t(code, 'verified'))]),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              Chip(label: Text('${t(code, 'experienceYearsLabel')}: ${w.experienceYears}')),
              Chip(label: Text('${t(code, 'availability')}: ${t(code, w.availability)}')),
              if (locality != null) Chip(label: Text(locality.name(code))),
              if (district != null) Chip(label: Text(district.name(code))),
            ],
          ),
          if (w.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(w.description),
          ],
          if (w.skills.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(t(code, 'skills'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Wrap(spacing: 6, children: w.skills.map((s) => Chip(label: Text(s))).toList()),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _sendEnquiry,
                icon: const Icon(Icons.message),
                label: Text(t(code, 'sendEnquiry')),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _toggleBlock,
                icon: Icon(_isBlocked ? Icons.check : Icons.block),
                label: Text(_isBlocked ? t(code, 'unblockUser') : t(code, 'blockUser')),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('${t(code, 'reviewsForWorker')} (${_reviews.length})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          if (_reviews.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber),
                const SizedBox(width: 4),
                Text('${avgRating.toStringAsFixed(1)} ${t(code, 'averageRating')}'),
              ],
            ),
          ],
          const SizedBox(height: 8),
          if (_reviews.isEmpty)
            Text(t(code, 'noReviews'), style: const TextStyle(color: Colors.grey))
          else
            ..._reviews.map((r) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ...List.generate(5, (i) => Icon(i < r.rating ? Icons.star : Icons.star_border, size: 16, color: Colors.amber)),
                            const Spacer(),
                            Text(formatDateTime(r.createdAt, code), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                        if (r.text.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.text),
                        ],
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

