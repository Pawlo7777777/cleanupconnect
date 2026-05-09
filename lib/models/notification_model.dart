// models/notification_model.dart
import 'package:flutter/material.dart';

enum NotificationType {
  eventJoined,
  eventReminder,
  eventUpdate,
  eventFull,
  eventCompleted,


  // For organizers
  volunteerJoined,
  volunteerLeft, eventCancelled,
}

class NotificationModel {
  final String id;
  final String userId;        // User who receives the notification
  final String? relatedUserId; // User who triggered the notification (optional)
  final String? eventId;       // Related event (optional)
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.userId,
    this.relatedUserId,
    this.eventId,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationModel.fromMap(String id, Map<dynamic, dynamic> map) {
    return NotificationModel(
      id: id,
      userId: map['userId'] ?? '',
      relatedUserId: map['relatedUserId'],
      eventId: map['eventId'],
      type: NotificationType.values.firstWhere(
            (e) => e.toString() == map['type'],
        orElse: () => NotificationType.eventJoined,
      ),
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
      isRead: map['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'relatedUserId': relatedUserId,
      'eventId': eventId,
      'type': type.toString(),
      'title': title,
      'body': body,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'isRead': isRead,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? relatedUserId,
    String? eventId,
    NotificationType? type,
    String? title,
    String? body,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      relatedUserId: relatedUserId ?? this.relatedUserId,
      eventId: eventId ?? this.eventId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  String toString() {
    return 'NotificationModel(id: $id, type: $type, title: $title, isRead: $isRead)';
  }
}