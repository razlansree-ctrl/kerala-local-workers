class AppNotification {
  AppNotification({
    required this.id,
    required this.userId,
    required this.fromUserId,
    required this.title,
    required this.body,
    required this.type,
    required this.relatedId,
    required this.read,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String fromUserId;
  final String title;
  final String body;
  final String type;
  final String relatedId;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parse(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return null;
      }
    }

    return AppNotification(
      id: id,
      userId: (data['userId'] ?? '').toString(),
      fromUserId: (data['fromUserId'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      body: (data['body'] ?? '').toString(),
      type: (data['type'] ?? 'system').toString(),
      relatedId: (data['relatedId'] ?? '').toString(),
      read: data['read'] == true,
      createdAt: parse(data['createdAt']),
    );
  }
}