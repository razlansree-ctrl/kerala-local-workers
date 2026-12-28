import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';

class NotificationService {
  static const String _sentKeyPrefix = 'klw_notif_sent_';

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static Future<int> sentToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_sentKeyPrefix${_todayKey()}') ?? 0;
  }

  static Future<void> _incrementSent() async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_sentKeyPrefix${_todayKey()}';
    final current = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, current + 1);
  }

  static Future<bool> canSendMore() async {
    final sent = await sentToday();
    return sent < 20;
  }

  /// Sends an in-app notification to [toUserId] if the daily local limit allows.
  static Future<void> notify({
    required String toUserId,
    required String fromUserId,
    required String title,
    required String body,
    required String type,
    required String relatedId,
  }) async {
    if (toUserId == fromUserId) return;
    final allowed = await canSendMore();
    if (!allowed) return;
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': toUserId,
        'fromUserId': fromUserId,
        'title': title,
        'body': body,
        'type': type,
        'relatedId': relatedId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _incrementSent();
    } catch (_) {
      // Ignore notification failures; they must not block the main action.
    }
  }

  static Stream<List<AppNotification>> inboxStream(String uid) {
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final items = snap.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList();
      items.sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });
      return items;
    });
  }

  static Future<void> markRead(String notificationId) async {
    await FirebaseFirestore.instance.collection('notifications').doc(notificationId).update({'read': true});
  }

  static Future<void> markAllRead(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .get();
    final batch = FirebaseFirestore.instance.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}