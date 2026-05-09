// services/notification_service.dart
import 'package:firebase_database/firebase_database.dart';
import '../models/notification_model.dart';

class NotificationService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  Future<String> createNotification(NotificationModel notification) async {
    final newRef = _db.child('notifications').push();
    await newRef.set(notification.toMap());
    return newRef.key!;
  }

  Stream<List<NotificationModel>> getUserNotificationsStream(String userId) {
    return _db
        .child('notifications')
        .orderByChild('userId')
        .equalTo(userId)
        .onValue
        .map((event) {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return [];

      final notifications = (data as Map<dynamic, dynamic>)
          .entries
          .where((e) => e.value is Map)
          .map((e) => NotificationModel.fromMap(
        e.key.toString(),
        Map<dynamic, dynamic>.from(e.value as Map),
      ))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return notifications;
    });
  }

  Future<void> markAsRead(String notificationId) async {
    await _db.child('notifications/$notificationId/isRead').set(true);
  }

  Future<void> markAllAsRead(String userId) async {
    final snapshot = await _db
        .child('notifications')
        .orderByChild('userId')
        .equalTo(userId)
        .get();

    if (snapshot.exists && snapshot.value is Map) {
      final notifications = snapshot.value as Map<dynamic, dynamic>;
      final updates = <String, dynamic>{};

      for (final key in notifications.keys) {
        updates['notifications/$key/isRead'] = true;
      }

      if (updates.isNotEmpty) {
        await _db.update(updates);
      }
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    await _db.child('notifications/$notificationId').remove();
  }
}