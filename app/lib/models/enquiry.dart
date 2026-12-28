class Enquiry {
  Enquiry({
    required this.id,
    required this.customerId,
    required this.workerId,
    required this.message,
    required this.status,
    required this.reply,
    required this.workerPhone,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String customerId;
  final String workerId;
  final String message;
  final String status;
  final String reply;
  final String workerPhone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Enquiry.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parse(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return null;
      }
    }

    return Enquiry(
      id: id,
      customerId: (data['customerId'] ?? '').toString(),
      workerId: (data['workerId'] ?? '').toString(),
      message: (data['message'] ?? '').toString(),
      status: (data['status'] ?? 'open').toString(),
      reply: (data['reply'] ?? '').toString(),
      workerPhone: (data['workerPhone'] ?? '').toString(),
      createdAt: parse(data['createdAt']),
      updatedAt: parse(data['updatedAt']),
    );
  }
}