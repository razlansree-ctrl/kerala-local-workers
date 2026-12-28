import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../services/reference_service.dart';
import '../widgets/common.dart';

class WorkerOnboardingScreen extends StatefulWidget {
  const WorkerOnboardingScreen({super.key, required this.uid, required this.languageCode});

  final String uid;
  final String languageCode;

  @override
  State<WorkerOnboardingScreen> createState() => _WorkerOnboardingScreenState();
}

class _WorkerOnboardingScreenState extends State<WorkerOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _experience = TextEditingController(text: '1');
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _skills = TextEditingController();

  List<Map<String, String>> _categories = [];
  List<Map<String, String>> _districts = [];
  List<Map<String, String>> _localities = [];

  String? _profession;
  String? _district;
  String? _locality;
  int _radius = 10;
  bool _loadingData = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
  }

  Future<void> _loadReferenceData() async {
    try {
      await ReferenceService.load();

      final cats = ReferenceService.categories
          .map((c) => {'id': c.id, 'name': c.name(widget.languageCode)})
          .toList();
      final dists = ReferenceService.districts
          .map((d) => {'id': d.id, 'name': d.name(widget.languageCode)})
          .toList();
      final locs = ReferenceService.localities
          .map((l) => {
                'id': l.id,
                'name': l.name(widget.languageCode),
                'districtId': l.districtId,
              })
          .toList();

      if (cats.isEmpty) {
        cats.add(const {'id': 'plumber', 'name': 'Plumber'});
      }
      if (dists.isEmpty) {
        dists.add(const {'id': 'kollam', 'name': 'Kollam'});
      }
      if (locs.isEmpty) {
        locs.add(const {'id': 'kollam-kundara', 'name': 'Kundara', 'districtId': 'kollam'});
      }

      setState(() {
        _categories = cats;
        _districts = dists;
        _localities = locs;
        _profession = _categories.first['id'];
        _district = _districts.first['id'];
        _updateLocality();
        _loadingData = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loadingData = false;
      });
    }
  }

  void _updateLocality() {
    final matches = _localities.where((l) => l['districtId'] == _district).toList();
    if (matches.isNotEmpty) {
      _locality = matches.first['id'];
    } else if (_localities.isNotEmpty) {
      _locality = _localities.first['id'];
    }
  }

  List<Map<String, String>> get _filteredLocalities {
    final matches = _localities.where((l) => l['districtId'] == _district).toList();
    return matches.isEmpty ? _localities : matches;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_profession == null || _district == null || _locality == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final req = await Geolocator.requestPermission();
        if (req == LocationPermission.denied || req == LocationPermission.deniedForever) {
          throw Exception(t(widget.languageCode, 'locationNeeded'));
        }
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      final coarseLat = (pos.latitude * 100).round() / 100.0;
      final coarseLng = (pos.longitude * 100).round() / 100.0;

      final skillList = _skills.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .take(10)
          .toList();

      final batch = FirebaseFirestore.instance.batch();
      final workerRef = FirebaseFirestore.instance.collection('workers').doc(widget.uid);
      final privateRef = FirebaseFirestore.instance.collection('workerPrivate').doc(widget.uid);

      batch.set(workerRef, {
        'userId': widget.uid,
        'fullName': _name.text.trim(),
        'photoUrl': '',
        'professionId': _profession,
        'skills': skillList,
        'experienceYears': int.tryParse(_experience.text.trim()) ?? 0,
        'description': _description.text.trim(),
        'districtId': _district,
        'localityId': _locality,
        'publicGeoPoint': GeoPoint(coarseLat, coarseLng),
        'publicGeohash': _geohash(coarseLat, coarseLng, 5),
        'workingRadiusKm': _radius.toDouble(),
        'serviceAreaIds': [_locality],
        'workPhotoUrls': <String>[],
        'availability': 'available',
        'status': 'pending',
        'verified': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(privateRef, {
        'geoPoint': GeoPoint(pos.latitude, pos.longitude),
        'phone': _phone.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _geohash(double lat, double lon, int precision) {
    const base32 = '0123456789bcdefghjkmnpqrstvwxyz';
    double latMin = -90, latMax = 90, lonMin = -180, lonMax = 180;
    int idx = 0, bit = 0;
    bool even = true;
    final buffer = StringBuffer();
    while (buffer.length < precision) {
      if (even) {
        final mid = (lonMin + lonMax) / 2;
        if (lon > mid) {
          idx = idx * 2 + 1;
          lonMin = mid;
        } else {
          idx = idx * 2;
          lonMax = mid;
        }
      } else {
        final mid = (latMin + latMax) / 2;
        if (lat > mid) {
          idx = idx * 2 + 1;
          latMin = mid;
        } else {
          idx = idx * 2;
          latMax = mid;
        }
      }
      even = !even;
      if (++bit == 5) {
        buffer.write(base32[idx]);
        bit = 0;
        idx = 0;
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loadingData) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'onboardingTitle'))),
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
                    child: const Icon(Icons.badge_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(code, 'onboardingTitle'),
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t(code, 'workerDesc'),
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
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(
                      labelText: t(code, 'fullName'),
                      prefixIcon: const Icon(Icons.person_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _profession,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t(code, 'profession'),
                      prefixIcon: const Icon(Icons.handyman_rounded),
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c['id'], child: Text(c['name']!, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => _profession = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _experience,
                    decoration: InputDecoration(
                      labelText: t(code, 'experience'),
                      prefixIcon: const Icon(Icons.workspace_premium_rounded),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _description,
                    decoration: InputDecoration(
                      labelText: t(code, 'description'),
                      prefixIcon: const Icon(Icons.description_rounded),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _district,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t(code, 'district'),
                      prefixIcon: const Icon(Icons.location_city_rounded),
                    ),
                    items: _districts
                        .map((d) => DropdownMenuItem(value: d['id'], child: Text(d['name']!, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _district = v;
                      _updateLocality();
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
                    items: _filteredLocalities
                        .map((l) => DropdownMenuItem(value: l['id'], child: Text(l['name']!, overflow: TextOverflow.ellipsis)))
                        .toList(),
                    onChanged: (v) => setState(() => _locality = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: _radius,
                    decoration: InputDecoration(
                      labelText: t(code, 'serviceRadius'),
                      prefixIcon: const Icon(Icons.radar_rounded),
                    ),
                    items: const [5, 10, 20, 30, 50]
                        .map((r) => DropdownMenuItem(value: r, child: Text('$r')))
                        .toList(),
                    onChanged: (v) => setState(() => _radius = v ?? 10),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _skills,
                    decoration: const InputDecoration(
                      labelText: 'Skills (comma separated)',
                      prefixIcon: Icon(Icons.auto_awesome_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    decoration: InputDecoration(
                      labelText: t(code, 'phone'),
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
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
                ),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 20),
              label: Text(_submitting ? t(code, 'loading') : t(code, 'submit')),
            ),
          ],
        ),
      ),
    );
  }
}
