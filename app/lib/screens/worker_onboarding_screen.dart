import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/strings.dart';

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
      final catSnap = await FirebaseFirestore.instance.collection('categories').get();
      final distSnap = await FirebaseFirestore.instance.collection('districts').get();
      final locSnap = await FirebaseFirestore.instance.collection('localities').get();

      final cats = catSnap.docs
          .map((d) => {'id': d.id, 'name': (d.data()['nameEnglish'] ?? d.id).toString()})
          .toList();
      final dists = distSnap.docs
          .map((d) => {'id': d.id, 'name': (d.data()['nameEnglish'] ?? d.id).toString()})
          .toList();
      final locs = locSnap.docs
          .map((d) => {
                'id': d.id,
                'name': (d.data()['nameMalayalam'] ?? d.data()['nameEnglish'] ?? d.id).toString(),
                'districtId': (d.data()['districtId'] ?? '').toString(),
              })
          .toList();

      if (cats.isEmpty) {
        cats.addAll(const [
          {'id': 'plumber', 'name': 'Plumber'},
          {'id': 'electrician', 'name': 'Electrician'},
          {'id': 'carpenter', 'name': 'Carpenter'},
          {'id': 'painter', 'name': 'Painter'},
          {'id': 'mason', 'name': 'Mason'},
          {'id': 'driver', 'name': 'Driver'},
          {'id': 'cleaner', 'name': 'Cleaner'},
          {'id': 'other', 'name': 'Other'},
        ]);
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
      return Scaffold(body: Center(child: Text(t(code, 'loading'))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'onboardingTitle'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: t(code, 'fullName')),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _profession,
              decoration: InputDecoration(labelText: t(code, 'profession')),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c['id'], child: Text(c['name']!)))
                  .toList(),
              onChanged: (v) => setState(() => _profession = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _experience,
              decoration: InputDecoration(labelText: t(code, 'experience')),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: InputDecoration(labelText: t(code, 'description')),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _district,
              decoration: InputDecoration(labelText: t(code, 'district')),
              items: _districts
                  .map((d) => DropdownMenuItem(value: d['id'], child: Text(d['name']!)))
                  .toList(),
              onChanged: (v) => setState(() {
                _district = v;
                _updateLocality();
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _locality,
              decoration: InputDecoration(labelText: t(code, 'locality')),
              items: _filteredLocalities
                  .map((l) => DropdownMenuItem(value: l['id'], child: Text(l['name']!)))
                  .toList(),
              onChanged: (v) => setState(() => _locality = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _radius,
              decoration: InputDecoration(labelText: t(code, 'serviceRadius')),
              items: const [5, 10, 20, 30, 50]
                  .map((r) => DropdownMenuItem(value: r, child: Text('$r')))
                  .toList(),
              onChanged: (v) => setState(() => _radius = v ?? 10),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _skills,
              decoration: const InputDecoration(labelText: 'Skills (comma separated)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: InputDecoration(labelText: t(code, 'phone')),
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.trim().length < 6) ? 'Required' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? t(code, 'loading') : t(code, 'submit')),
            ),
          ],
        ),
      ),
    );
  }
}
