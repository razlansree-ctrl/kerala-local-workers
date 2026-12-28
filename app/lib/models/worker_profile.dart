import 'package:cloud_firestore/cloud_firestore.dart';

class WorkerProfile {
  WorkerProfile({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.photoUrl,
    required this.professionId,
    required this.skills,
    required this.experienceYears,
    required this.description,
    required this.districtId,
    required this.localityId,
    required this.publicLat,
    required this.publicLng,
    required this.workingRadiusKm,
    required this.serviceAreaIds,
    required this.availability,
    required this.status,
    required this.verified,
  });

  final String id;
  final String userId;
  final String fullName;
  final String photoUrl;
  final String professionId;
  final List<String> skills;
  final int experienceYears;
  final String description;
  final String districtId;
  final String localityId;
  final double publicLat;
  final double publicLng;
  final double workingRadiusKm;
  final List<String> serviceAreaIds;
  final String availability;
  final String status;
  final bool verified;

  factory WorkerProfile.fromMap(String id, Map<String, dynamic> data) {
    final gp = data['publicGeoPoint'];
    double lat = 0, lng = 0;
    if (gp is GeoPoint) {
      lat = gp.latitude;
      lng = gp.longitude;
    }
    return WorkerProfile(
      id: id,
      userId: (data['userId'] ?? id).toString(),
      fullName: (data['fullName'] ?? '').toString(),
      photoUrl: (data['photoUrl'] ?? '').toString(),
      professionId: (data['professionId'] ?? '').toString(),
      skills: List<String>.from(data['skills'] ?? const []),
      experienceYears: (data['experienceYears'] ?? 0) as int,
      description: (data['description'] ?? '').toString(),
      districtId: (data['districtId'] ?? '').toString(),
      localityId: (data['localityId'] ?? '').toString(),
      publicLat: lat,
      publicLng: lng,
      workingRadiusKm: (data['workingRadiusKm'] ?? 10).toDouble(),
      serviceAreaIds: List<String>.from(data['serviceAreaIds'] ?? const []),
      availability: (data['availability'] ?? 'available').toString(),
      status: (data['status'] ?? 'pending').toString(),
      verified: data['verified'] == true,
    );
  }
}