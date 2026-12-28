import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint;

class Category {
  Category({required this.id, required this.nameEn, required this.nameMl, this.active = true});
  final String id;
  final String nameEn;
  final String nameMl;
  final bool active;

  factory Category.fromMap(String id, Map<String, dynamic> d) => Category(
        id: id,
        nameEn: (d['nameEnglish'] ?? id).toString(),
        nameMl: (d['nameMalayalam'] ?? d['nameEnglish'] ?? id).toString(),
        active: d['active'] != false,
      );

  String name(String code) => code == 'ml' ? nameMl : nameEn;
}

class District {
  District({required this.id, required this.nameEn, required this.nameMl, required this.lat, required this.lng});
  final String id;
  final String nameEn;
  final String nameMl;
  final double lat;
  final double lng;

  factory District.fromMap(String id, Map<String, dynamic> d) {
    final gp = d['geoPoint'];
    double lat = 0, lng = 0;
    if (gp is Map) {
      lat = (gp['latitude'] ?? 0).toDouble();
      lng = (gp['longitude'] ?? 0).toDouble();
    } else if (gp is GeoPoint) {
      lat = gp.latitude;
      lng = gp.longitude;
    }
    return District(
      id: id,
      nameEn: (d['nameEnglish'] ?? id).toString(),
      nameMl: (d['nameMalayalam'] ?? d['nameEnglish'] ?? id).toString(),
      lat: lat,
      lng: lng,
    );
  }

  String name(String code) => code == 'ml' ? nameMl : nameEn;
}

class Locality {
  Locality({required this.id, required this.districtId, required this.nameEn, required this.nameMl, required this.lat, required this.lng});
  final String id;
  final String districtId;
  final String nameEn;
  final String nameMl;
  final double lat;
  final double lng;

  factory Locality.fromMap(String id, Map<String, dynamic> d) {
    final gp = d['geoPoint'];
    double lat = 0, lng = 0;
    if (gp is Map) {
      lat = (gp['latitude'] ?? 0).toDouble();
      lng = (gp['longitude'] ?? 0).toDouble();
    } else if (gp is GeoPoint) {
      lat = gp.latitude;
      lng = gp.longitude;
    }
    return Locality(
      id: id,
      districtId: (d['districtId'] ?? '').toString(),
      nameEn: (d['nameEnglish'] ?? id).toString(),
      nameMl: (d['nameMalayalam'] ?? d['nameEnglish'] ?? id).toString(),
      lat: lat,
      lng: lng,
    );
  }

  String name(String code) => code == 'ml' ? nameMl : nameEn;
}