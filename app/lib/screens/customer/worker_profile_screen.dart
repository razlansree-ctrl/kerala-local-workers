import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/review.dart';
import '../../models/worker_profile.dart';
import '../../services/job_service.dart';
import '../../services/limits_service.dart';
import '../../services/reference_service.dart';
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
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
            tooltip: _isBlocked ? t(code, 'unblockUser') : t(code, 'blockUser'),
            icon: Icon(_isBlocked ? Icons.block_rounded : Icons.block_outlined),
            onPressed: _toggleBlock,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          KlwCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InitialsAvatar(name: w.fullName, radius: 36, photoUrl: w.photoUrl),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(w.fullName, style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            category?.name(code) ?? w.professionId,
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                          if (w.verified) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(20)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.verified_rounded, color: AppColors.primary, size: 15),
                                  const SizedBox(width: 4),
                                  Text(t(code, 'verified'), style: const TextStyle(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Tag(icon: Icons.workspace_premium_rounded, text: '${t(code, 'experienceYearsLabel')}: ${w.experienceYears}'),
                    _Tag(icon: Icons.circle, text: '${t(code, 'availability')}: ${t(code, w.availability)}'),
                    if (locality != null) _Tag(icon: Icons.location_on_rounded, text: locality.name(code)),
                    if (district != null) _Tag(icon: Icons.location_city_rounded, text: district.name(code)),
                  ],
                ),
              ],
            ),
          ),
          if (w.description.isNotEmpty) ...[
            const SizedBox(height: 14),
            KlwCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 7),
                      Text(t(code, 'description'), style: Theme.of(context).textTheme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(w.description, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          ],
          if (w.skills.isNotEmpty) ...[
            const SizedBox(height: 14),
            KlwCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.primary),
                      const SizedBox(width: 7),
                      Text(t(code, 'skills'), style: Theme.of(context).textTheme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: w.skills.map((s) => Chip(label: Text(s))).toList()),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _sendEnquiry,
                  icon: const Icon(Icons.message_rounded, size: 20),
                  label: Text(t(code, 'sendEnquiry')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleBlock,
                  icon: Icon(_isBlocked ? Icons.check_rounded : Icons.block_rounded, size: 19),
                  label: Text(_isBlocked ? t(code, 'unblockUser') : t(code, 'blockUser')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionTitle(text: '${t(code, 'reviewsForWorker')} (${_reviews.length})'),
          if (_reviews.isNotEmpty)
            KlwCard(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: AppColors.warning, size: 24),
                  const SizedBox(width: 6),
                  Text(
                    avgRating.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t(code, 'averageRating'), style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5))),
                ],
              ),
            ),
          if (_reviews.isEmpty)
            KlwCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  const Icon(Icons.rate_review_outlined, size: 36, color: AppColors.textMuted),
                  const SizedBox(height: 8),
                  Text(t(code, 'noReviews'), style: const TextStyle(color: AppColors.textMuted)),
                ],
              ),
            )
          else
            ..._reviews.map((r) => KlwCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ...List.generate(5, (i) => Icon(i < r.rating ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: AppColors.warning)),
                          const Spacer(),
                          Text(formatDateTime(r.createdAt, code), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                      if (r.text.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(r.text, style: const TextStyle(height: 1.4)),
                      ],
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.mintSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ],
      ),
    );
  }
}
