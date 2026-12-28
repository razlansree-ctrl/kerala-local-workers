import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reference_data.dart';

class ReferenceService {
  static List<Category> _categories = [];
  static List<District> _districts = [];
  static List<Locality> _localities = [];
  static bool _loaded = false;

  static bool get loaded => _loaded;
  static List<Category> get categories => _categories;
  static List<District> get districts => _districts;
  static List<Locality> get localities => _localities;

  static Future<void> load() async {
    if (_loaded) return;
    final db = FirebaseFirestore.instance;
    final cats = await db.collection('categories').get();
    final dists = await db.collection('districts').get();
    final locs = await db.collection('localities').get();

    _categories = cats.docs.map((d) => Category.fromMap(d.id, d.data())).toList();
    _districts = dists.docs.map((d) => District.fromMap(d.id, d.data())).toList();
    _localities = locs.docs.map((d) => Locality.fromMap(d.id, d.data())).toList();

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