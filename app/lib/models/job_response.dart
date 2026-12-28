class JobResponse {
  JobResponse({
    required this.id,
    required this.jobRequestId,
    required this.workerId,
    required this.customerId,
    required this.action,
    required this.estimateAmount,
    required this.message,
    required this.workerPhone,
    this.createdAt,
  });

  final String id;
  final String jobRequestId;
  final String workerId;
  final String customerId;
  final String action;
  final double estimateAmount;
  final String message;
  final String workerPhone;
  final DateTime? createdAt;

  factory JobResponse.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parse(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      try {
        return (v as dynamic).toDate() as DateTime;
      } catch (_) {
        return null;
      }
    }

    return JobResponse(
      id: id,
      jobRequestId: (data['jobRequestId'] ?? '').toString(),
      workerId: (data['workerId'] ?? '').toString(),
      customerId: (data['customerId'] ?? '').toString(),
      action: (data['action'] ?? 'accepted').toString(),
      estimateAmount: (data['estimateAmount'] ?? 0).toDouble(),
      message: (data['message'] ?? '').toString(),
      workerPhone: (data['workerPhone'] ?? '').toString(),
      createdAt: parse(data['createdAt']),
    );
  }
}