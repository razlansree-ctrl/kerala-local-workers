import 'package:cloud_firestore/cloud_firestore.dart';

class LimitsService {
  static DateTime _startOfDay() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static Future<int> jobsCreatedToday(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collection('jobRequests')
        .where('customerId', isEqualTo: uid)
        .get();
    final start = _startOfDay();
    int count = 0;
    for (final d in snap.docs) {
      final data = d.data();
      final createdAt = data['createdAt'];
      DateTime? dt;
      if (createdAt is DateTime) dt = createdAt;
      else {
        try {
          dt = (createdAt as dynamic)?.toDate() as DateTime?;
        } catch (_) {
          dt = null;
        }
      }
      if (dt != null && dt.toLocal().isAfter(start)) count++;
    }
    return count;
  }

  static Future<int> enquiriesCreatedToday(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collection('enquiries')
        .where('customerId', isEqualTo: uid)
        .get();
    final start = _startOfDay();
    int count = 0;
    for (final d in snap.docs) {
      final data = d.data();
      final createdAt = data['createdAt'];
      DateTime? dt;
      if (createdAt is DateTime) dt = createdAt;
      else {
        try {
          dt = (createdAt as dynamic)?.toDate() as DateTime?;
        } catch (_) {
          dt = null;
        }
      }
      if (dt != null && dt.toLocal().isAfter(start)) count++;
    }
    return count;
  }

  static const int maxJobsPerDay = 5;
  static const int maxEnquiriesPerDay = 10;
}