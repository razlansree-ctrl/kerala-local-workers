class Review {
  Review({
    required this.id,
    required this.jobRequestId,
    required this.customerId,
    required this.workerId,
    required this.rating,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String jobRequestId;
  final String customerId;
  final String workerId;
  final int rating;
  final String text;
  final DateTime? createdAt;

  factory Review.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parse(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return null;
      }
    }

    return Review(
      id: id,
      jobRequestId: (data['jobRequestId'] ?? id).toString(),
      customerId: (data['customerId'] ?? '').toString(),
      workerId: (data['workerId'] ?? '').toString(),
      rating: (data['rating'] ?? 0) as int,
      text: (data['text'] ?? '').toString(),
      createdAt: parse(data['createdAt']),
    );
  }
}