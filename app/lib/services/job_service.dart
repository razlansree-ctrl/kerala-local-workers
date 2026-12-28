import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/job_request.dart';
import 'notification_service.dart';

class JobService {
  static final _db = FirebaseFirestore.instance;

  /// Creates a job request and its private document in one batch.
  /// Returns the new job id.
  static Future<String> createJob({
    required String customerId,
    required String categoryId,
    required String description,
    required String districtId,
    required String localityId,
    required String areaName,
    required String preferredTime,
    required String contactPhone,
    required double lat,
    required double lng,
    required String customerName,
  }) async {
    final jobId = _db.collection('jobRequests').doc().id;
    final jobRef = _db.collection('jobRequests').doc(jobId);
    final privateRef = _db.collection('jobPrivate').doc(jobId);

    final batch = _db.batch();
    batch.set(jobRef, {
      'customerId': customerId,
      'categoryId': categoryId,
      'description': description,
      'photoUrls': <String>[],
      'districtId': districtId,
      'localityId': localityId,
      'areaName': areaName,
      'preferredTime': preferredTime,
      'status': 'open',
      'chosenWorkerId': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(privateRef, {
      'customerId': customerId,
      'geoPoint': GeoPoint(lat, lng),
      'contactPhone': contactPhone,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    // Notify nearby approved workers of the same profession (best effort).
    try {
      final workersSnap = await _db
          .collection('workers')
          .where('status', isEqualTo: 'approved')
          .where('professionId', isEqualTo: categoryId)
          .where('availability', isEqualTo: 'available')
          .limit(100)
          .get();
      final locality = areaName;
      int sent = 0;
      for (final w in workersSnap.docs) {
        if (sent >= 20) break;
        final wid = w.id;
        if (wid == customerId) continue;
        await NotificationService.notify(
          toUserId: wid,
          fromUserId: customerId,
          title: 'New job nearby',
          body: '$customerName posted a job in $locality.',
          type: 'job',
          relatedId: jobId,
        );
        sent++;
      }
    } catch (_) {}

    return jobId;
  }

  static Future<void> respondToJob({
    required String jobId,
    required String workerId,
    required String customerId,
    required String action,
    required double estimateAmount,
    required String message,
    required String workerPhone,
  }) async {
    final responseId = '${jobId}_$workerId';
    final ref = _db.collection('jobResponses').doc(responseId);

    final data = <String, dynamic>{
      'jobRequestId': jobId,
      'workerId': workerId,
      'customerId': customerId,
      'action': action,
      'estimateAmount': estimateAmount,
      'message': message,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (action == 'accepted') {
      data['workerPhone'] = workerPhone;
    }

    // Create or update depending on existence.
    final existing = await ref.get();
    if (existing.exists) {
      // update only allowed fields
      final updateData = <String, dynamic>{
        'action': action,
        'estimateAmount': estimateAmount,
        'message': message,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (action == 'accepted') updateData['workerPhone'] = workerPhone;
      await ref.update(updateData);
    } else {
      await ref.set(data);
    }

    await NotificationService.notify(
      toUserId: customerId,
      fromUserId: workerId,
      title: 'New response to your job',
      body: 'A worker responded to your job request.',
      type: 'response',
      relatedId: jobId,
    );
  }

  static Future<void> chooseWorker({
    required String jobId,
    required String chosenWorkerId,
  }) async {
    await _db.collection('jobRequests').doc(jobId).update({
      'status': 'assigned',
      'chosenWorkerId': chosenWorkerId,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final jobDoc = await _db.collection('jobRequests').doc(jobId).get();
    final customerId = jobDoc.data()?['customerId'] as String? ?? '';

    await NotificationService.notify(
      toUserId: chosenWorkerId,
      fromUserId: customerId,
      title: 'You were chosen for a job',
      body: 'A customer chose you for a job.',
      type: 'chosen',
      relatedId: jobId,
    );
  }

  static Future<void> cancelJob({
    required String jobId,
  }) async {
    await _db.collection('jobRequests').doc(jobId).update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> completeJob({
    required String jobId,
  }) async {
    final jobDoc = await _db.collection('jobRequests').doc(jobId).get();
    final customerId = jobDoc.data()?['customerId'] as String? ?? '';
    await _db.collection('jobRequests').doc(jobId).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.notify(
      toUserId: customerId,
      fromUserId: jobDoc.data()?['chosenWorkerId'] as String? ?? '',
      title: 'Job completed',
      body: 'Your job has been marked as completed.',
      type: 'completed',
      relatedId: jobId,
    );
  }

  static Future<void> submitReview({
    required String jobId,
    required String customerId,
    required String workerId,
    required int rating,
    required String text,
  }) async {
    await _db.collection('reviews').doc(jobId).set({
      'jobRequestId': jobId,
      'customerId': customerId,
      'workerId': workerId,
      'rating': rating,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.notify(
      toUserId: workerId,
      fromUserId: customerId,
      title: 'New review',
      body: 'A customer left a review for your work.',
      type: 'system',
      relatedId: jobId,
    );
  }

  static Future<void> createEnquiry({
    required String customerId,
    required String workerId,
    required String message,
  }) async {
    await _db.collection('enquiries').add({
      'customerId': customerId,
      'workerId': workerId,
      'message': message,
      'status': 'open',
      'reply': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await NotificationService.notify(
      toUserId: workerId,
      fromUserId: customerId,
      title: 'New enquiry',
      body: 'A customer sent you an enquiry.',
      type: 'enquiry',
      relatedId: '',
    );
  }

  static Future<void> replyEnquiry({
    required String enquiryId,
    required String status,
    required String reply,
    required String workerPhone,
  }) async {
    final data = <String, dynamic>{
      'status': status,
      'reply': reply,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (workerPhone.isNotEmpty) data['workerPhone'] = workerPhone;
    await _db.collection('enquiries').doc(enquiryId).update(data);

    // Notify customer: need customerId; fetch doc.
    try {
      final doc = await _db.collection('enquiries').doc(enquiryId).get();
      final customerId = doc.data()?['customerId'] as String? ?? '';
      final workerId = doc.data()?['workerId'] as String? ?? '';
      await NotificationService.notify(
        toUserId: customerId,
        fromUserId: workerId,
        title: 'Enquiry replied',
        body: 'A worker replied to your enquiry.',
        type: 'enquiry',
        relatedId: enquiryId,
      );
    } catch (_) {}
  }

  static Future<void> blockUser({
    required String blockerId,
    required String blockedId,
  }) async {
    await _db.collection('blocks').add({
      'blockerId': blockerId,
      'blockedId': blockedId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> unblockUser(String blockDocId) async {
    await _db.collection('blocks').doc(blockDocId).delete();
  }

  static Future<List<String>> blockedIds(String uid) async {
    final snap = await _db.collection('blocks').where('blockerId', isEqualTo: uid).get();
    return snap.docs.map((d) => (d.data()['blockedId'] ?? '').toString()).toList();
  }

  static Future<Map<String, String>> blockDocIds(String uid) async {
    final snap = await _db.collection('blocks').where('blockerId', isEqualTo: uid).get();
    final map = <String, String>{};
    for (final d in snap.docs) {
      final blockedId = (d.data()['blockedId'] ?? '').toString();
      map[blockedId] = d.id;
    }
    return map;
  }
}