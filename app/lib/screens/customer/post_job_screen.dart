import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/reference_data.dart';
import '../../services/job_service.dart';
import '../../services/limits_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _areaName = TextEditingController();
  final _preferredTime = TextEditingController();
  final _contactPhone = TextEditingController();

  List<Category> get _categories => ReferenceService.categories;
  List<District> get _districts => ReferenceService.districts;
  List<Locality> _localities = [];

  String? _category;
  String? _district;
  String? _locality;
  bool _loadingData = true;
  bool _submitting = false;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await ReferenceService.load();
    if (ReferenceService.categories.isNotEmpty) _category = ReferenceService.categories.first.id;
    if (ReferenceService.districts.isNotEmpty) _district = ReferenceService.districts.first.id;
    _updateLocalities();
    setState(() => _loadingData = false);
  }

  void _updateLocalities() {
    if (_district == null) return;
    _localities = ReferenceService.localitiesFor(_district!);
    if (_localities.isNotEmpty) _locality = _localities.first.id;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null || _district == null || _locality == null) return;

    final today = await LimitsService.jobsCreatedToday(widget.uid);
    if (today >= LimitsService.maxJobsPerDay) {
      setState(() => _error = t(widget.languageCode, 'limitReached'));
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });

    try {
      // location
      double lat = 0, lng = 0;
      try {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm != LocationPermission.denied && perm != LocationPermission.deniedForever) {
          final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
          lat = pos.latitude;
          lng = pos.longitude;
        }
      } catch (_) {}
      if (lat == 0 && lng == 0) {
        final d = ReferenceService.districtById(_district!);
        if (d != null) {
          lat = d.lat;
          lng = d.lng;
        }
      }

      // customer name
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(widget.uid).get();
      final customerName = (userDoc.data()?['name'] ?? 'Customer').toString();

      final locality = ReferenceService.localityById(_locality!);
      final areaName = _areaName.text.trim().isEmpty
          ? (locality?.name(widget.languageCode) ?? _locality!)
          : _areaName.text.trim();

      await JobService.createJob(
        customerId: widget.uid,
        categoryId: _category!,
        description: _description.text.trim(),
        districtId: _district!,
        localityId: _locality!,
        areaName: areaName,
        preferredTime: _preferredTime.text.trim(),
        contactPhone: _contactPhone.text.trim(),
        lat: lat,
        lng: lng,
        customerName: customerName,
      );

      setState(() {
        _success = t(widget.languageCode, 'jobPosted');
        _description.clear();
        _areaName.clear();
        _preferredTime.clear();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loadingData) {
      return Scaffold(body: Center(child: Text(t(code, 'loading'))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'postJobTitle'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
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
                    child: const Icon(Icons.add_task_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(code, 'postJobTitle'),
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t(code, 'noJobsHint'),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            KlwCard(
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _category,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t(code, 'profession'),
                      prefixIcon: const Icon(Icons.handyman_rounded),
                    ),
                    items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name(code), overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    decoration: InputDecoration(
                      labelText: t(code, 'jobDescription'),
                      prefixIcon: const Icon(Icons.description_rounded),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _district,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t(code, 'district'),
                      prefixIcon: const Icon(Icons.location_city_rounded),
                    ),
                    items: _districts.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name(code), overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setState(() {
                      _district = v;
                      _updateLocalities();
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _locality,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t(code, 'locality'),
                      prefixIcon: const Icon(Icons.pin_drop_rounded),
                    ),
                    items: _localities.map((l) => DropdownMenuItem(value: l.id, child: Text(l.name(code), overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (v) => setState(() => _locality = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _areaName,
                    decoration: InputDecoration(
                      labelText: t(code, 'areaName'),
                      prefixIcon: const Icon(Icons.map_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _preferredTime,
                    decoration: InputDecoration(
                      labelText: t(code, 'preferredTime'),
                      prefixIcon: const Icon(Icons.schedule_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _contactPhone,
                    decoration: InputDecoration(
                      labelText: t(code, 'contactPhone'),
                      prefixIcon: const Icon(Icons.phone_rounded),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().length < 6) ? 'Required' : null,
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _Banner(message: _error!, color: AppColors.danger, icon: Icons.error_outline_rounded),
            ],
            if (_success != null) ...[
              const SizedBox(height: 12),
              _Banner(message: _success!, color: AppColors.primary, icon: Icons.check_circle_outline_rounded),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(_submitting ? t(code, 'loading') : t(code, 'submitJob')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.message, required this.color, required this.icon});
  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 14))),
        ],
      ),
    );
  }
}
