import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/geo.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../models/reference_data.dart';
import '../../models/worker_profile.dart';
import '../../services/job_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';
import 'worker_profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String? _profession;
  String? _district;
  int _radius = 20;
  bool _loading = true;
  bool _locating = false;
  double? _myLat;
  double? _myLng;
  String? _error;
  List<WorkerProfile> _results = [];
  List<String> _blocked = [];
  Map<String, String> _blockDocIds = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await ReferenceService.load();
    _blocked = await JobService.blockedIds(widget.uid);
    _blockDocIds = await JobService.blockDocIds(widget.uid);
    if (ReferenceService.categories.isNotEmpty) {
      _profession = ReferenceService.categories.first.id;
    }
    if (ReferenceService.districts.isNotEmpty) {
      _district = ReferenceService.districts.first.id;
    }
    setState(() => _loading = false);
    await _locate();
    await _search();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        setState(() => _locating = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.medium);
      setState(() {
        _myLat = pos.latitude;
        _myLng = pos.longitude;
        _locating = false;
      });
    } catch (_) {
      setState(() => _locating = false);
    }
  }

  Future<void> _search() async {
    if (_profession == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var q = FirebaseFirestore.instance
          .collection('workers')
          .where('status', isEqualTo: 'approved')
          .where('professionId', isEqualTo: _profession)
          .where('availability', isEqualTo: 'available')
          .limit(100);
      final snap = await q.get();
      final workers = snap.docs.map((d) => WorkerProfile.fromMap(d.id, d.data())).toList();

      final myLat = _myLat ?? (ReferenceService.districtById(_district ?? '')?.lat ?? 0);
      final myLng = _myLng ?? (ReferenceService.districtById(_district ?? '')?.lng ?? 0);

      final filtered = <WorkerProfile>[];
      for (final w in workers) {
        if (_blocked.contains(w.id)) continue;
        // Profession filter (server-side already, kept here as a safety net).
        if (_profession != null && _profession!.isNotEmpty && w.professionId != _profession) continue;
        // District filter: only show workers in the selected district.
        if (_district != null && _district!.isNotEmpty && w.districtId != _district) continue;
        if (myLat != 0 && myLng != 0 && w.publicLat != 0) {
          final dist = haversineKm(myLat, myLng, w.publicLat, w.publicLng);
          if (dist <= _radius) {
            filtered.add(w);
          }
        } else {
          filtered.add(w);
        }
      }
      // sort by distance
      filtered.sort((a, b) {
        if (myLat == 0 || myLng == 0) return a.fullName.compareTo(b.fullName);
        final da = haversineKm(myLat, myLng, a.publicLat, a.publicLng);
        final db = haversineKm(myLat, myLng, b.publicLat, b.publicLng);
        return da.compareTo(db);
      });

      setState(() {
        _results = filtered;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'searchWorkers'))),
      body: _loading && _results.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _profession,
                              decoration: InputDecoration(labelText: t(code, 'profession')),
                              items: ReferenceService.categories
                                  .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name(code))))
                                  .toList(),
                              onChanged: (v) {
                                setState(() => _profession = v);
                                _search();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _district,
                              decoration: InputDecoration(labelText: t(code, 'district')),
                              items: ReferenceService.districts
                                  .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name(code))))
                                  .toList(),
                              onChanged: (v) {
                                setState(() => _district = v);
                                _search();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _radius,
                              decoration: InputDecoration(labelText: t(code, 'radius')),
                              items: const [5, 10, 20, 30, 50]
                                  .map((r) => DropdownMenuItem(value: r, child: Text('$r km')))
                                  .toList(),
                              onChanged: (v) {
                                setState(() => _radius = v ?? 20);
                                _search();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _locating ? null : _locate,
                              icon: const Icon(Icons.my_location),
                              label: Text(_locating ? t(code, 'loading') : t(code, 'locationNeeded').replaceAll(' is needed.', '')),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(_error!, style: const TextStyle(color: Colors.red)),
                  ),
                Expanded(
                  child: _results.isEmpty
                      ? EmptyState(message: t(code, 'noWorkersFound'))
                      : ListView.builder(
                          itemCount: _results.length,
                          itemBuilder: (context, i) {
                            final w = _results[i];
                            final dist = (_myLat != null && _myLng != null && w.publicLat != 0)
                                ? haversineKm(_myLat!, _myLng!, w.publicLat, w.publicLng)
                                : null;
                            final locality = ReferenceService.localityById(w.localityId);
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: ListTile(
                                leading: InitialsAvatar(name: w.fullName),
                                title: Text(w.fullName),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${ReferenceService.categoryById(w.professionId)?.name(code) ?? w.professionId} • ${w.experienceYears} yr'),
                                    if (locality != null) Text('${locality.name(code)} • ${w.availability}'),
                                    if (dist != null) Text(formatDistance(dist, code)),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: w.verified ? const Icon(Icons.verified, color: Colors.green) : null,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WorkerProfileScreen(
                                      workerId: w.id,
                                      uid: widget.uid,
                                      languageCode: code,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}