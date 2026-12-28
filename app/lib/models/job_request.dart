class JobRequest {
  JobRequest({
    required this.id,
    required this.customerId,
    required this.categoryId,
    required this.description,
    required this.photoUrls,
    required this.districtId,
    required this.localityId,
    required this.areaName,
    required this.preferredTime,
    required this.status,
    required this.chosenWorkerId,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
  });

  final String id;
  final String customerId;
  final String categoryId;
  final String description;
  final List<String> photoUrls;
  final String districtId;
  final String localityId;
  final String areaName;
  final String preferredTime;
  final String status;
  final String chosenWorkerId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  factory JobRequest.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parse(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return null;
      }
    }

    return JobRequest(
      id: id,
      customerId: (data['customerId'] ?? '').toString(),
      categoryId: (data['categoryId'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      photoUrls: List<String>.from(data['photoUrls'] ?? const []),
      districtId: (data['districtId'] ?? '').toString(),
      localityId: (data['localityId'] ?? '').toString(),
      areaName: (data['areaName'] ?? '').toString(),
      preferredTime: (data['preferredTime'] ?? '').toString(),
      status: (data['status'] ?? 'open').toString(),
      chosenWorkerId: (data['chosenWorkerId'] ?? '').toString(),
      createdAt: parse(data['createdAt']),
      updatedAt: parse(data['updatedAt']),
      completedAt: parse(data['completedAt']),
    );
  }
}