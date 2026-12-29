import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show rootBundle;

class SeedService {
  static const _adminEmail = 'razlansree@gmail.com';

  static bool isAdminEmail(String? email) =>
      email != null && email.trim().toLowerCase() == _adminEmail.toLowerCase();

  static Future<List<Map<String, dynamic>>> _loadAsset(String path) async {
    final raw = await rootBundle.loadString(path);
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  static Future<void> claimAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !isAdminEmail(user.email)) return;
    final db = FirebaseFirestore.instance;
    final ref = db.collection('admins').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    try {
      await ref.set({
        'email': user.email,
        'name': (user.displayName == null || user.displayName!.trim().isEmpty)
            ? 'Admin'
            : user.displayName!.trim(),
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Ignore; rules may reject or it may already exist.
    }
  }

  // Writes the bundled reference data if the categories collection is empty.
  // Only the admin Gmail can do this (rules allow write only for admins).
  static Future<void> seedIfEmpty() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !isAdminEmail(user.email)) return;
    await claimAdmin();

    final db = FirebaseFirestore.instance;
    final check = await db.collection('categories').limit(1).get();
    if (check.docs.isNotEmpty) return; // already seeded

    final cats = await _loadAsset('assets/data/categories.json');
    final dists = await _loadAsset('assets/data/districts.json');
    final locs = await _loadAsset('assets/data/localities.json');

    final batch = db.batch();
    for (final c in cats) {
      batch.set(db.collection('categories').doc(c['id'] as String), {
        'nameEnglish': c['nameEnglish'],
        'nameMalayalam': c['nameMalayalam'],
        'icon': c['icon'],
        'order': c['order'],
        'active': c['active'],
      });
    }
    for (final d in dists) {
      final gp = d['geoPoint'] as Map<String, dynamic>;
      batch.set(db.collection('districts').doc(d['id'] as String), {
        'nameEnglish': d['nameEnglish'],
        'nameMalayalam': d['nameMalayalam'],
        'geoPoint': GeoPoint(
          (gp['latitude'] as num).toDouble(),
          (gp['longitude'] as num).toDouble(),
        ),
      });
    }
    for (final l in locs) {
      final gp = l['geoPoint'] as Map<String, dynamic>;
      batch.set(db.collection('localities').doc(l['id'] as String), {
        'districtId': l['districtId'],
        'nameEnglish': l['nameEnglish'],
        'nameMalayalam': l['nameMalayalam'],
        'geoPoint': GeoPoint(
          (gp['latitude'] as num).toDouble(),
          (gp['longitude'] as num).toDouble(),
        ),
      });
    }
    await batch.commit();
  }

  // Replaces the Firestore category list with the bundled list.
  // Only the admin Gmail can do this.
  static Future<void> syncCategories() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !isAdminEmail(user.email)) return;
    await claimAdmin();

    final db = FirebaseFirestore.instance;
    final cats = await _loadAsset('assets/data/categories.json');
    final newIds = cats.map((c) => c['id'] as String).toSet();

    final batch = db.batch();
    for (final c in cats) {
      batch.set(
        db.collection('categories').doc(c['id'] as String),
        {
          'nameEnglish': c['nameEnglish'],
          'nameMalayalam': c['nameMalayalam'],
          'icon': c['icon'],
          'order': c['order'],
          'active': c['active'],
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();

    final existing = await db.collection('categories').get();
    final deleteBatch = db.batch();
    for (final d in existing.docs) {
      if (!newIds.contains(d.id)) {
        deleteBatch.delete(d.reference);
      }
    }
    await deleteBatch.commit();
  }
}
