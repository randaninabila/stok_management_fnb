import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'asia-southeast2');

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('notifications');

  // Stream notifikasi khusus untuk UID pengguna tertentu.
  // Sorting dilakukan di client agar tidak memerlukan composite index.
  Stream<List<NotificationModel>> getUserNotifications(String uid) {
    if (uid.trim().isEmpty) {
      return Stream.value(const <NotificationModel>[]);
    }

    return _collection
        .where('recipientUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => NotificationModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)),
      );
      return list;
    });
  }

  Stream<int> getUnreadCount(String uid) {
    return getUserNotifications(uid).map(
      (list) => list.where((item) => !item.isRead).length,
    );
  }

  Future<void> markAsRead(String notificationId) async {
    if (notificationId.trim().isEmpty) return;

    try {
      final callable = _functions.httpsCallable('markNotificationRead');
      await callable.call<Map<String, dynamic>>({
        'notificationId': notificationId,
      });
    } catch (_) {
      // Fallback ke update Firestore yang dibatasi rules hanya pada isRead & readAt.
      await _collection.doc(notificationId).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> markAllAsRead() async {
    final callable = _functions.httpsCallable('markAllNotificationsRead');
    await callable.call<Map<String, dynamic>>({});
  }
}
