import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../shared/notifications_screen.dart';
import 'job_detail_screen.dart';
import 'worker_profile_screen.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../../models/app_notification.dart';
import '../../models/job_request.dart';
import '../../models/worker_profile.dart';
import '../../services/notification_service.dart';
import '../../services/reference_service.dart';
import '../../widgets/common.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({
    super.key,
    required this.uid,
    required this.languageCode,
    required this.onTabChange,
    this.onCategorySelected,
  });

  final String uid;
  final String languageCode;
  final void Function(int index) onTabChange;
  final void Function(String categoryId)? onCategorySelected;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _loadReference();
  }

  Future<void> _loadReference() async {
    await ReferenceService.load();
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final user = FirebaseAuth.instance.currentUser;
    final displayName = (user?.displayName ?? '').trim();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(top: 12, bottom: 28),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _HomeTopBar(uid: widget.uid, code: code),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _SearchBar(code: code, onTap: () => widget.onTabChange(1)),
                  ),
                  const SizedBox(width: 10),
                  _UserChip(
                    name: displayName.isEmpty ? t(code, 'profile') : displayName,
                    photoUrl: user?.photoURL ?? '',
                    onTap: () => widget.onTabChange(4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeading(text: t(code, 'serviceCategories')),
            const SizedBox(height: 8),
            _CategoryStrip(
              code: code,
              ready: _ready,
              onSelected: (id) {
                if (widget.onCategorySelected != null) {
                  widget.onCategorySelected!(id);
                } else {
                  widget.onTabChange(1);
                }
              },
            ),
            const SizedBox(height: 16),
            _SectionHeading(
              text: t(code, 'localProviders'),
              actionLabel: t(code, 'seeAll'),
              onAction: () => widget.onTabChange(1),
            ),
            const SizedBox(height: 4),
            _ProviderStrip(uid: widget.uid, code: code),
            const SizedBox(height: 16),
            _SectionHeading(
              text: t(code, 'recentActivity'),
              actionLabel: t(code, 'viewAll'),
              onAction: () => widget.onTabChange(3),
            ),
            const SizedBox(height: 4),
            _JobStrip(uid: widget.uid, code: code, onTabChange: widget.onTabChange),
          ],
        ),
      ),
    );
  }
}

IconData _categoryIcon(String id) {
  switch (id) {
    case 'electrician':
      return Icons.electrical_services_rounded;
    case 'plumber':
      return Icons.plumbing_rounded;
    case 'carpenter':
      return Icons.carpenter_rounded;
    case 'painter':
    case 'wall-painting':
    case 'texture-designer-painting':
      return Icons.format_paint_rounded;
    case 'mason':
      return Icons.construction_rounded;
    case 'welder':
      return Icons.local_fire_department_rounded;
    case 'tile-flooring':
    case 'glass-aluminium':
      return Icons.window_rounded;
    case 'false-ceiling':
    case 'roof-waterproofing':
    case 'interior-work':
      return Icons.home_repair_service_rounded;
    case 'ac-technician':
      return Icons.ac_unit_rounded;
    case 'refrigerator-repair':
    case 'inverter-generator-repair':
      return Icons.electrical_services_rounded;
    case 'washing-machine-repair':
    case 'tv-electronics-repair':
      return Icons.handyman_rounded;
    case 'car-mechanic':
    case 'driver':
      return Icons.car_repair_rounded;
    case 'bike-mechanic':
    case 'auto-rickshaw-mechanic':
    case 'tyre-puncture':
    case 'car-wash':
      return Icons.handyman_rounded;
    case 'house-cleaning':
    case 'deep-cleaning':
    case 'maid':
      return Icons.cleaning_services_rounded;
    case 'pest-control':
      return Icons.handyman_rounded;
    case 'gardener':
      return Icons.yard_rounded;
    case 'cook':
      return Icons.handyman_rounded;
    case 'babysitter':
    case 'elder-care-helper':
      return Icons.person_rounded;
    case 'polish-varnish':
      return Icons.handyman_rounded;
    case 'barber':
    case 'tailor':
      return Icons.content_cut_rounded;
    case 'makeup-artist':
    case 'mehndi-artist':
    case 'photographer':
    case 'videographer':
    case 'laundry-ironing':
    case 'event-helper':
      return Icons.handyman_rounded;
    case 'computer-laptop-repair':
    case 'mobile-repair':
    case 'cctv-installation':
    case 'network-wifi-setup':
    case 'data-entry':
      return Icons.handyman_rounded;
    case 'packers-movers':
    case 'delivery-helper':
    case 'water-can-delivery':
      return Icons.handyman_rounded;
    case 'security-guard':
    case 'tutor':
    case 'other-local-service':
      return Icons.handyman_rounded;
    // Legacy IDs kept for existing worker data.
    case 'cleaner':
      return Icons.cleaning_services_rounded;
    case 'aluminium-fabricator':
      return Icons.window_rounded;
    case 'construction-worker':
      return Icons.engineering_rounded;
    case 'mechanic':
      return Icons.car_repair_rounded;
    case 'other-skilled':
    case 'other-unskilled':
      return Icons.handyman_rounded;
    default:
      return Icons.handyman_rounded;
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({required this.uid, required this.code});
  final String uid;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.home_repair_service_rounded, color: AppColors.primary, size: 32),
        const SizedBox(width: 8),
        const Text(
          'KLW',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w900,
            fontSize: 25,
            letterSpacing: 0.4,
            height: 1.05,
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Kerala Local Workers',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600, fontSize: 11.5),
          ),
        ),
        StreamBuilder<List<AppNotification>>(
          stream: NotificationService.inboxStream(uid),
          builder: (context, snap) {
            final unread = (snap.data ?? []).where((n) => !n.read).length;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(uid: uid, languageCode: code),
                    ),
                  ),
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
                if (unread > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$unread',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.code, required this.onTap});
  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(color: Color(0x0F1B6668), blurRadius: 12, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 21),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t(code, 'searchWorkersHint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.name, required this.photoUrl, required this.onTap});
  final String name;
  final String photoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InitialsAvatar(name: name, radius: 19, photoUrl: photoUrl),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 62),
            child: Text(
              first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.text, this.actionLabel, this.onAction});
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
            ),
          ),
          if (actionLabel != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.code, required this.ready, required this.onSelected});
  final String code;
  final bool ready;
  final void Function(String categoryId) onSelected;

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const SizedBox(
        height: 88,
        child: Center(
          child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
        ),
      );
    }
    final cats = ReferenceService.categories;
    if (cats.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final c = cats[i];
          return _CategoryTile(
            icon: _categoryIcon(c.id),
            label: c.name(code),
            onTap: () => onSelected(c.id),
          );
        },
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 82,
          height: 86,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1C5F63), Color(0xFF2B8387)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Color(0x331B6668), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 27),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderStrip extends StatelessWidget {
  const _ProviderStrip({required this.uid, required this.code});
  final String uid;
  final String code;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('workers')
          .where('status', isEqualTo: 'approved')
          .where('availability', isEqualTo: 'available')
          .limit(6)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 242,
            child: Center(
              child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
            ),
          );
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlwCard(
              child: Text(t(code, 'noNearbyWorkers'), style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
            ),
          );
        }
        final workers = (snap.data?.docs ?? []).map((d) => WorkerProfile.fromMap(d.id, d.data())).toList();
        if (workers.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlwCard(
              child: Row(
                children: [
                  const PillIcon(icon: Icons.people_outline_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t(code, 'noNearbyWorkers'),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return SizedBox(
          height: 242,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: workers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final w = workers[i];
              final category = ReferenceService.categoryById(w.professionId);
              final locality = ReferenceService.localityById(w.localityId);
              final district = ReferenceService.districtById(w.districtId);
              final place = [
                if (locality != null) locality.name(code),
                if (district != null) district.name(code),
              ].join(', ');
              return _ProviderCard(
                worker: w,
                code: code,
                role: category?.name(code) ?? w.professionId,
                place: place.isEmpty ? 'Kerala' : place,
                onOpen: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkerProfileScreen(workerId: w.id, uid: uid, languageCode: code),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.worker,
    required this.code,
    required this.role,
    required this.place,
    required this.onOpen,
  });

  final WorkerProfile worker;
  final String code;
  final String role;
  final String place;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 166,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(color: Color(0x141B6668), blurRadius: 14, offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      InitialsAvatar(name: worker.fullName, radius: 26, photoUrl: worker.photoUrl),
                      if (worker.verified)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                            child: const Icon(Icons.verified_rounded, color: AppColors.primary, size: 16),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  worker.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
                const SizedBox(height: 1),
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.workspace_premium_rounded, size: 13, color: AppColors.warning),
                    const SizedBox(width: 3),
                    Text(
                      '${worker.experienceYears} ${t(code, 'yearsShort')}',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textDark),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 3,
                      height: 3,
                      decoration: const BoxDecoration(color: AppColors.textMuted, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            worker.verified ? Icons.verified_rounded : Icons.bolt_rounded,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              worker.verified ? t(code, 'verified') : t(code, 'online'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFD5ECE8), Color(0xFFE7F3F1)]),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on_rounded, size: 13, color: AppColors.primary),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 32,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                    ),
                    onPressed: onOpen,
                    child: Text(
                      t(code, 'viewProfile'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JobStrip extends StatelessWidget {
  const _JobStrip({required this.uid, required this.code, required this.onTabChange});
  final String uid;
  final String code;
  final void Function(int index) onTabChange;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('jobRequests')
          .where('customerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlwCard(
              child: Text(t(code, 'errorGeneric'), style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
            ),
          );
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlwCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
                    child: const Icon(Icons.work_off_rounded, color: AppColors.primary, size: 28),
                  ),
                  const SizedBox(height: 12),
                  Text(t(code, 'noJobsTitle'), style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    t(code, 'noJobsHint'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: () => onTabChange(2),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(t(code, 'postFirstJob')),
                  ),
                ],
              ),
            ),
          );
        }
        final jobs = docs.map((d) => JobRequest.fromMap(d.id, d.data())).toList();
        jobs.sort((a, b) {
          final ad = a.createdAt;
          final bd = b.createdAt;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        });
        return SizedBox(
          height: 206,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            itemCount: jobs.length > 6 ? 6 : jobs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final j = jobs[i];
              return _JobCard(
                job: j,
                code: code,
                onOpen: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomerJobDetailScreen(jobId: j.id, uid: uid, languageCode: code),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.code, required this.onOpen});
  final JobRequest job;
  final String code;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final category = ReferenceService.categoryById(job.categoryId);
    final meta = '${category?.name(code) ?? job.categoryId} • ${job.areaName}';
    return SizedBox(
      width: 166,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(color: Color(0x141B6668), blurRadius: 14, offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 78,
                  child: Stack(
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFD5ECE8), Color(0xFFEFF8F6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(color: Color(0x331B6668), blurRadius: 10, offset: Offset(0, 4)),
                              ],
                            ),
                            child: Icon(_categoryIcon(job.categoryId), color: Colors.white, size: 25),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Transform.scale(
                          scale: 0.86,
                          child: StatusChip(status: job.status, languageCode: code),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Text(
                            job.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.25),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 7),
                        SizedBox(
                          height: 30,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(30),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                            ),
                            onPressed: onOpen,
                            child: Text(
                              t(code, 'viewDetails'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
