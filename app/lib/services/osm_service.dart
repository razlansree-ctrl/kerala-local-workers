import 'dart:convert';
import 'dart:io';

import 'package:latlong2/latlong.dart';

class OsmBusiness {
  final String id;
  final String name;
  final String category;
  final double lat;
  final double lng;
  final String address;
  final String? phone;
  final Map<String, String> tags;

  OsmBusiness({
    required this.id,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
    required this.address,
    this.phone,
    this.tags = const {},
  });
}

class OsmService {
  static const _overpassUrl = 'https://overpass-api.de/api/interpreter';

  static List<String> _tagFilters(String categoryId) {
    switch (categoryId) {
      case 'plumber':
        return ['"craft"="plumber"', '"shop"="plumbing"'];
      case 'electrician':
        return ['"craft"="electrician"', '"shop"="electrical"'];
      case 'painter':
        return ['"craft"="painter"'];
      case 'welder':
        return ['"craft"="welder"'];
      case 'cleaner':
        return ['"craft"="cleaner"', '"shop"="cleaning"', '"office"="cleaning"'];
      case 'aluminium-fabricator':
        return ['"craft"="metal_construction"'];
      case 'carpenter':
        return ['"craft"="carpenter"'];
      case 'mason':
        return ['"craft"="mason"'];
      case 'mechanic':
        return ['"craft"="mechanic"', '"shop"="car_repair"'];
      case 'ac-technician':
        return ['"craft"="hvac"', '"shop"="hvac"', '"shop"="air_conditioning"'];
      case 'gardener':
        return ['"craft"="gardener"'];
      case 'tailor':
        return ['"craft"="tailor"', '"shop"="tailor"'];
      default:
        return ['"craft"'];
    }
  }

  static String _buildQuery(String categoryId, double lat, double lng, int radiusMeters) {
    final filters = _tagFilters(categoryId);
    final parts = <String>[];
    for (final f in filters) {
      parts.add('node[$f](around:$radiusMeters,$lat,$lng);');
      parts.add('way[$f](around:$radiusMeters,$lat,$lng);');
    }
    // Fallback broad search for "other" categories: all craft/shop service nodes.
    if (categoryId == 'other-skilled' || categoryId == 'other-unskilled' || categoryId == 'construction-worker') {
      parts.add('node["shop"~"^(car_repair|electrical|plumbing|paint|tailor|cleaning|hvac|furniture)\$"](around:$radiusMeters,$lat,$lng);');
    }
    return '[out:json][timeout:25];(${parts.join()});out center 100;';
  }

  static Future<List<OsmBusiness>> search({
    required String categoryId,
    required double lat,
    required double lng,
    required int radiusKm,
  }) async {
    final radiusMeters = radiusKm * 1000;
    final query = _buildQuery(categoryId, lat, lng, radiusMeters);
    final client = HttpClient();
    try {
      final uri = Uri.parse(_overpassUrl);
      final req = await client.postUrl(uri);
      req.headers.set('Content-Type', 'application/x-www-form-urlencoded');
      req.headers.set('User-Agent', 'in.keralalocalworkers.app');
      req.write('data=${Uri.encodeComponent(query)}');
      final res = await req.close();
      if (res.statusCode != 200) return [];
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final elements = (json['elements'] as List<dynamic>? ?? []);
      final results = <OsmBusiness>[];
      final seen = <String>{};
      for (final e in elements) {
        final m = e as Map<String, dynamic>;
        final type = (m['type'] ?? '').toString();
        final idNum = m['id'];
        final tags = (m['tags'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k.toString(), v.toString()));
        double? lat2;
        double? lng2;
        if (m['lat'] != null && m['lon'] != null) {
          lat2 = (m['lat'] as num).toDouble();
          lng2 = (m['lon'] as num).toDouble();
        } else if (m['center'] != null) {
          final c = m['center'] as Map<String, dynamic>;
          lat2 = (c['lat'] as num).toDouble();
          lng2 = (c['lon'] as num).toDouble();
        }
        if (lat2 == null || lng2 == null) continue;
        final name = tags['name'] ?? tags['operator'] ?? 'Unnamed business';
        if (name.trim().isEmpty) continue;
        final key = '$type:$idNum';
        if (seen.contains(key)) continue;
        seen.add(key);
        final phone = tags['phone'] ?? tags['contact:phone'] ?? tags['mobile'] ?? tags['contact:mobile'];
        final address = _address(tags);
        results.add(OsmBusiness(
          id: key,
          name: name,
          category: categoryId,
          lat: lat2,
          lng: lng2,
          address: address,
          phone: (phone != null && phone.trim().isNotEmpty) ? phone.trim() : null,
          tags: tags,
        ));
      }
      return results;
    } catch (_) {
      return [];
    } finally {
      client.close();
    }
  }

  static String _address(Map<String, String> tags) {
    final parts = <String>[];
    final street = tags['addr:street'];
    final house = tags['addr:housenumber'];
    final suburb = tags['addr:suburb'] ?? tags['addr:neighbourhood'];
    final city = tags['addr:city'] ?? tags['addr:town'] ?? tags['addr:village'];
    final postcode = tags['addr:postcode'];
    if (house != null) parts.add(house);
    if (street != null) parts.add(street);
    if (suburb != null) parts.add(suburb);
    if (city != null) parts.add(city);
    if (postcode != null) parts.add(postcode);
    if (parts.isEmpty) {
      // Fall back to a coordinate hint; never invent an address.
      return '';
    }
    return parts.join(', ');
  }
}