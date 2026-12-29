import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/reference_data.dart';
import 'seed_service.dart';

class ReferenceService {
  static List<Category> _categories = [];
  static List<District> _districts = [];
  static List<Locality> _localities = [];
  static bool _loaded = false;

  static bool get loaded => _loaded;
  static List<Category> get categories => _categories;
  static List<District> get districts => _districts;
  static List<Locality> get localities => _localities;

  static Future<List<Map<String, dynamic>>> _loadAsset(String path) async {
    final raw = await rootBundle.loadString(path);
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  static Future<void> load() async {
    if (_loaded) return;
    final db = FirebaseFirestore.instance;

    // Try Firestore first.
    List<Category> fsCats = [];
    List<District> fsDists = [];
    List<Locality> fsLocs = [];
    try {
      final cats = await db.collection('categories').get();
      fsCats = cats.docs.map((d) => Category.fromMap(d.id, d.data())).toList();
      final dists = await db.collection('districts').get();
      fsDists = dists.docs.map((d) => District.fromMap(d.id, d.data())).toList();
      final locs = await db.collection('localities').get();
      fsLocs = locs.docs.map((d) => Locality.fromMap(d.id, d.data())).toList();
    } catch (_) {}

    final fsHasData = fsCats.isNotEmpty && fsDists.isNotEmpty && fsLocs.isNotEmpty;
    if (fsHasData) {
      _categories = fsCats;
      _districts = fsDists;
      _localities = fsLocs;
      try {
        await SeedService.syncCategories();
        final cats2 = await db.collection('categories').get();
        if (cats2.docs.isNotEmpty) {
          _categories = cats2.docs.map((d) => Category.fromMap(d.id, d.data())).toList();
        }
      } catch (_) {}
    } else {
      // Fall back to bundled assets so dropdowns are never empty.
      try {
        final cats = await _loadAsset('assets/data/categories.json');
        final dists = await _loadAsset('assets/data/districts.json');
        final locs = await _loadAsset('assets/data/localities.json');
        _categories = cats.map((e) => Category.fromMap(e['id'] as String, Map<String, dynamic>.from(e))).toList();
        _districts = dists.map((e) => District.fromMap(e['id'] as String, Map<String, dynamic>.from(e))).toList();
        _localities = locs.map((e) => Locality.fromMap(e['id'] as String, Map<String, dynamic>.from(e))).toList();
      } catch (_) {}

      // If signed in as the admin Gmail, seed Firestore (and claim admin).
      try {
        await SeedService.seedIfEmpty();
        await SeedService.syncCategories();
        final cats2 = await db.collection('categories').get();
        if (cats2.docs.isNotEmpty) {
          _categories = cats2.docs.map((d) => Category.fromMap(d.id, d.data())).toList();
        }
        final dists2 = await db.collection('districts').get();
        if (dists2.docs.isNotEmpty) {
          _districts = dists2.docs.map((d) => District.fromMap(d.id, d.data())).toList();
        }
        final locs2 = await db.collection('localities').get();
        if (locs2.docs.isNotEmpty) {
          _localities = locs2.docs.map((d) => Locality.fromMap(d.id, d.data())).toList();
        }
      } catch (_) {}
    }

    _categories.sort((a, b) => a.nameEn.compareTo(b.nameEn));
    _districts.sort((a, b) => a.nameEn.compareTo(b.nameEn));
    _loaded = true;
  }

  static List<Locality> localitiesFor(String districtId) {
    final matches = _localities.where((l) => l.districtId == districtId).toList();
    return matches.isEmpty ? _localities : matches;
  }

  static Category? categoryById(String id) {
    try {
      return _categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  static District? districtById(String id) {
    try {
      return _districts.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  static Locality? localityById(String id) {
    try {
      return _localities.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }
}
