import 'package:car_shop/features/notifications/data/models/notification_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationRepository {
  final FirebaseFirestore _firestore;

  NotificationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _itemsRef(String workerId) =>
      _firestore.collection('notifications').doc(workerId).collection('items');

  Stream<List<WorkerNotificationModel>> getWorkerNotifications(
      String workerId) {
    return _itemsRef(workerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => WorkerNotificationModel.fromMap(d.data(), d.id))
            .toList());
  }

  Stream<int> getUnreadCount(String workerId) {
    return _itemsRef(workerId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.size);
  }

  Future<void> markAsRead(String workerId, String notificationId) async {
    await _itemsRef(workerId).doc(notificationId).update({'read': true});
  }

  Future<void> markAllAsRead(String workerId) async {
    final batch = _firestore.batch();
    final snap =
        await _itemsRef(workerId).where('read', isEqualTo: false).get();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }
}
