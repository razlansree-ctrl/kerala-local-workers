import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/geo.dart';
import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/worker_profile.dart';
import '../../services/job_service.dart';
import '../../services/reference_service.dart';
import '../../services/osm_service.dart';
import '../../widgets/common.dart';
import 'worker_profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.uid, required this.languageCode, this.initialProfession});
  final String uid;
  final String languageCode;
  final String? initialProfession;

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
  List<OsmBusiness> _osmResults = [];
  bool _osmLoading = false;
  String? _osmError;
  List<String> _blocked = [];
  Map<String, String> _blockDocIds = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProfession != widget.initialProfession &&
        widget.initialProfession != null &&
        ReferenceService.categoryById(widget.initialProfession!) != null) {
      setState(() => _profession = widget.initialProfession);
      _search();
    }
  }

  Future<void> _init() async {
    await ReferenceService.load();
    _blocked = await JobService.blockedIds(widget.uid);
    _blockDocIds = await JobService.blockDocIds(widget.uid);
    if (ReferenceService.categories.isNotEmpty) {
      final wanted = widget.initialProfession;
      _profession = (wanted != null && ReferenceService.categoryById(wanted) != null)
          ? wanted
          : ReferenceService.categories.first.id;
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
      _osmError = null;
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
        if (_profession != null && _profession!.isNotEmpty && w.professionId != _profession) continue;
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

      // OSM businesses (rate-limited, best effort).
      if (myLat != 0 && myLng != 0) {
        setState(() => _osmLoading = true);
        try {
          final osm = await OsmService.search(
            categoryId: _profession!,
            lat: myLat,
            lng: myLng,
            radiusKm: _radius,
          );
          // Dedupe by name + rounded coordinates.
          final seen = <String>{};
          final deduped = <OsmBusiness>[];
          for (final b in osm) {
            final key = '${b.name.toLowerCase()}_${b.lat.toStringAsFixed(3)}_${b.lng.toStringAsFixed(3)}';
            if (seen.contains(key)) continue;
            seen.add(key);
            deduped.add(b);
          }
          if (mounted) {
            setState(() {
              _osmResults = deduped;
              _osmLoading = false;
            });
          }
        } catch (e) {
          if (mounted) {
            setState(() {
              _osmError = e.toString();
              _osmLoading = false;
            });
          }
        }
      } else {
        setState(() {
          _osmResults = [];
          _osmLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
        _osmLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final myLat = _myLat ?? (ReferenceService.districtById(_district ?? '')?.lat ?? 0);
    final myLng = _myLng ?? (ReferenceService.districtById(_district ?? '')?.lng ?? 0);

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'searchWorkers'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: KlwCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _profession,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: t(code, 'profession'),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          ),
                          items: ReferenceService.categories
                              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name(code), overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            setState(() => _profession = v);
                            _search();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _district,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: t(code, 'district'),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          ),
                          items: ReferenceService.districts
                              .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name(code), overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            setState(() => _district = v);
                            _search();
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _radius,
                          isExpanded: true,
                          isDense: true,
                          decoration: InputDecoration(
                            labelText: t(code, 'radius'),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                          ),
                          items: const [5, 10, 20, 50]
                              .map((r) => DropdownMenuItem(value: r, child: Text('$r km')))
                              .toList(),
                          onChanged: (v) {
                            setState(() => _radius = v ?? 20);
                            _search();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(54),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: _locating ? null : _locate,
                          icon: _locating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.my_location_rounded, size: 18),
                          label: Text(
                            _locating ? t(code, 'loading') : t(code, 'useMyLocation'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _ErrorBanner(message: _error!),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _search,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  SectionHeader(
                    icon: Icons.verified_user_rounded,
                    title: t(code, 'klwWorkers'),
                    count: _results.length,
                  ),
                  if (_loading && _results.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_results.isEmpty)
                    PremiumEmptyState(
                      title: t(code, 'noWorkersFoundTitle'),
                      hint: t(code, 'noWorkersFoundHint'),
                      icon: Icons.person_search_rounded,
                    )
                  else
                    ..._results.map((w) {
                      final dist = (myLat != 0 && myLng != 0 && w.publicLat != 0)
                          ? haversineKm(myLat, myLng, w.publicLat, w.publicLng)
                          : null;
                      final locality = ReferenceService.localityById(w.localityId);
                      final district = ReferenceService.districtById(w.districtId);
                      final place = [
                        if (locality != null) locality.name(code),
                        if (district != null) district.name(code),
                      ].join(', ');
                      return KlwCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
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
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InitialsAvatar(name: w.fullName, radius: 28, photoUrl: w.photoUrl),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          w.fullName,
                                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (w.verified)
                                        const Icon(Icons.verified_rounded, color: AppColors.primary, size: 19),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    t(code, w.availability) == w.availability
                                        ? w.availability
                                        : '${ReferenceService.categoryById(w.professionId)?.name(code) ?? w.professionId} • ${t(code, w.availability)}',
                                    style: const TextStyle(color: AppColors.primary, fontSize: 13.5, fontWeight: FontWeight.w700),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 5),
                                  if (place.isNotEmpty)
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on_rounded, size: 15, color: AppColors.textMuted),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            place,
                                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  const SizedBox(height: 7),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _MiniTag(icon: Icons.workspace_premium_rounded, text: '${w.experienceYears} yr'),
                                      if (dist != null) _MiniTag(icon: Icons.near_me_rounded, text: formatDistance(dist, code)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 4, top: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  OnlineChip(text: t(code, 'online')),
                                  const SizedBox(height: 10),
                                  Material(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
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
                                      child: const SizedBox(
                                        width: 42,
                                        height: 42,
                                        child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 8),
                  SectionHeader(
                    icon: Icons.storefront_rounded,
                    title: t(code, 'osmBusinesses'),
                    count: _osmResults.length,
                    loading: _osmLoading,
                  ),
                  if (_osmError != null) _ErrorBanner(message: _osmError!),
                  if (_osmLoading && _osmResults.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (!_osmLoading && _osmResults.isEmpty)
                    PremiumEmptyState(
                      title: t(code, 'noBusinessesFound'),
                      hint: t(code, 'osmAttribution'),
                      icon: Icons.store_mall_directory_rounded,
                    )
                  else
                    ..._osmResults.map((b) => _OsmCard(
                          business: b,
                          code: code,
                          onCall: () => _call(b),
                          onDirections: () => _directions(b),
                          onMap: () => _openMap(b),
                        )),
                  const SizedBox(height: 8),
                  Text(
                    t(code, 'osmAttribution'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _call(OsmBusiness b) async {
    if (b.phone == null) return;
    final uri = Uri.parse('tel:${b.phone}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _directions(OsmBusiness b) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${b.lat},${b.lng}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openMap(OsmBusiness b) async {
    final code = widget.languageCode;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(b.name),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SizedBox(
          width: double.maxFinite,
          height: 320,
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(b.lat, b.lng),
                      initialZoom: 16,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'in.keralalocalworkers.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(b.lat, b.lng),
                            width: 44,
                            height: 44,
                            child: const Icon(Icons.location_on, color: AppColors.danger, size: 44),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(t(code, 'osmAttribution'), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final uri = Uri.parse('https://www.openstreetmap.org/?mlat=${b.lat}&mlon=${b.lng}#map=17/${b.lat}/${b.lng}');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            child: Text(t(code, 'viewOnMap')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(code, 'close'))),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.count,
    this.loading = false,
  });
  final IconData icon;
  final String title;
  final int count;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
            ),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
            child: Text('$count', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppColors.mintSoft, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Text(message, style: const TextStyle(color: AppColors.danger, fontSize: 13.5)),
    );
  }
}

class _OsmCard extends StatelessWidget {
  const _OsmCard({
    required this.business,
    required this.code,
    required this.onCall,
    required this.onDirections,
    required this.onMap,
  });
  final OsmBusiness business;
  final String code;
  final VoidCallback onCall;
  final VoidCallback onDirections;
  final VoidCallback onMap;

  @override
  Widget build(BuildContext context) {
    return KlwCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.storefront_rounded, color: AppColors.warning, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(business.name, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        t(code, 'osmNotVerified'),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.warning, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (business.address.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_rounded, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 5),
                Expanded(child: Text(business.address, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5))),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.phone_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  business.phone != null ? business.phone! : t(code, 'noPhoneListed'),
                  style: TextStyle(
                    color: business.phone != null ? AppColors.textDark : AppColors.textMuted,
                    fontSize: 13.5,
                    fontWeight: business.phone != null ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (business.phone != null) ...[
                Expanded(
                  child: _ActionButton(icon: Icons.call_rounded, label: t(code, 'call'), onTap: onCall),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _ActionButton(icon: Icons.directions_rounded, label: t(code, 'directions'), onTap: onDirections),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionButton(icon: Icons.map_rounded, label: t(code, 'viewOnMap'), onTap: onMap),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.mintSoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
