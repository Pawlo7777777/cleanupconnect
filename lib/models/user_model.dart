class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role; // 'organizer' or 'volunteer'
  final String? photoUrl;
  final Map<String, bool> joinedEvents; // eventId -> true
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
    this.joinedEvents = const {},
    required this.createdAt,
  });

  factory UserModel.fromMap(String uid, Map<dynamic, dynamic> map) {
    // Safely parse joinedEvents whether stored as Map or legacy List
    Map<String, bool> parsedJoinedEvents = {};
    final raw = map['joinedEvents'];
    if (raw is Map) {
      parsedJoinedEvents = Map<String, bool>.from(
        raw.map((k, v) => MapEntry(k.toString(), v == true)),
      );
    } else if (raw is List) {
      // Handle legacy List<String> data already in the database
      for (final item in raw) {
        if (item != null) {
          parsedJoinedEvents[item.toString()] = true;
        }
      }
    }

    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'volunteer',
      photoUrl: map['photoUrl'],
      joinedEvents: parsedJoinedEvents,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      'photoUrl': photoUrl,
      'joinedEvents': joinedEvents,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  // Convenience helpers
  bool hasJoinedEvent(String eventId) => joinedEvents.containsKey(eventId);

  List<String> get joinedEventIds => joinedEvents.keys.toList();

  int get joinedEventCount => joinedEvents.length;

  UserModel copyWith({
    String? name,
    String? photoUrl,
    Map<String, bool>? joinedEvents,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      joinedEvents: joinedEvents ?? this.joinedEvents,
      createdAt: createdAt,
    );
  }

  // Add an event to joinedEvents immutably
  UserModel withJoinedEvent(String eventId) {
    return copyWith(
      joinedEvents: {...joinedEvents, eventId: true},
    );
  }

  // Remove an event from joinedEvents immutably
  UserModel withoutJoinedEvent(String eventId) {
    final updated = Map<String, bool>.from(joinedEvents)..remove(eventId);
    return copyWith(joinedEvents: updated);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
          other is UserModel &&
              runtimeType == other.runtimeType &&
              uid == other.uid;

  @override
  int get hashCode => uid.hashCode;

  @override
  String toString() {
    return 'UserModel(uid: $uid, name: $name, email: $email, role: $role, '
        'joinedEvents: ${joinedEvents.length}, createdAt: $createdAt)';
  }
}