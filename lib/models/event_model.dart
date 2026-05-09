  class EventModel {
    final String id;
    final String title;
    final String description;
    final String location;
    final DateTime eventDate;
    final String organizerId;
    final String organizerName;
    final String? photoUrl;
    final Map<String, bool> volunteerIds; // uid -> true
    final int maxVolunteers;
    final String status; // 'upcoming', 'ongoing', 'completed', 'cancelled'
    final DateTime createdAt;

    EventModel({
      required this.id,
      required this.title,
      required this.description,
      required this.location,
      required this.eventDate,
      required this.organizerId,
      required this.organizerName,
      this.photoUrl,
      this.volunteerIds = const {},
      this.maxVolunteers = 50,
      this.status = 'upcoming',
      required this.createdAt,
    });

    factory EventModel.fromMap(String id, Map<dynamic, dynamic> map) {
      Map<String, bool> parsedVolunteerIds = {};
      final raw = map['volunteerIds'];

      if (raw is Map) {
        raw.forEach((k, v) {
          if (k != null) parsedVolunteerIds[k.toString()] = true;
        });
      } else if (raw is List) {
        for (final item in raw) {
          if (item != null) parsedVolunteerIds[item.toString()] = true;
        }
      }
      // if raw is null or any other type, parsedVolunteerIds stays {}

      return EventModel(
        id: id,
        title: map['title'] ?? '',
        description: map['description'] ?? '',
        location: map['location'] ?? '',
        eventDate: DateTime.fromMillisecondsSinceEpoch(
          map['eventDate'] ?? DateTime.now().millisecondsSinceEpoch,
        ),
        organizerId: map['organizerId'] ?? '',
        organizerName: map['organizerName'] ?? '',
        photoUrl: map['photoUrl'],
        volunteerIds: parsedVolunteerIds,
        maxVolunteers: map['maxVolunteers'] ?? 50,
        status: map['status'] ?? 'upcoming',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['createdAt'] ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    Map<String, dynamic> toMap() {
      return {
        'title': title,
        'description': description,
        'location': location,
        'eventDate': eventDate.millisecondsSinceEpoch,
        'organizerId': organizerId,
        'organizerName': organizerName,
        'photoUrl': photoUrl,
        // volunteerIds intentionally omitted — managed via joinEvent/leaveEvent
        'maxVolunteers': maxVolunteers,
        'status': status,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
    }

    // Convenience helpers
    bool hasVolunteer(String uid) => volunteerIds.containsKey(uid);
    List<String> get volunteerList => volunteerIds.keys.toList();
    int get volunteerCount => volunteerIds.length;

    bool get isFull => volunteerCount >= maxVolunteers;
    int get spotsLeft => maxVolunteers - volunteerCount;

    EventModel copyWith({
      String? title,
      String? description,
      String? location,
      DateTime? eventDate,
      String? photoUrl,
      Map<String, bool>? volunteerIds,
      int? maxVolunteers,
      String? status,
    }) {
      return EventModel(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        location: location ?? this.location,
        eventDate: eventDate ?? this.eventDate,
        organizerId: organizerId,
        organizerName: organizerName,
        photoUrl: photoUrl ?? this.photoUrl,
        volunteerIds: volunteerIds ?? this.volunteerIds,
        maxVolunteers: maxVolunteers ?? this.maxVolunteers,
        status: status ?? this.status,
        createdAt: createdAt,
      );
    }

    // Immutable join/leave helpers
    EventModel withVolunteer(String uid) {
      return copyWith(volunteerIds: {...volunteerIds, uid: true});
    }

    EventModel withoutVolunteer(String uid) {
      final updated = Map<String, bool>.from(volunteerIds)..remove(uid);
      return copyWith(volunteerIds: updated);
    }

    @override
    bool operator ==(Object other) =>
        identical(this, other) ||
            other is EventModel && runtimeType == other.runtimeType && id == other.id;

    @override
    int get hashCode => id.hashCode;

    @override
    String toString() =>
        'EventModel(id: $id, title: $title, volunteers: $volunteerCount/$maxVolunteers)';
  }