import 'package:firebase_database/firebase_database.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../models/volunteer_model.dart';

class DatabaseService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // ─── Events ──────────────────────────────────────────────

  Future<String> createEvent(EventModel event) async {
    final newRef = _db.child('events').push();
    await newRef.set(event.toMap());
    return newRef.key!;
  }

  Future<void> updateEvent(String eventId, Map<String, dynamic> data) async {
    await _db.child('events/$eventId').update(data);
  }

  Future<void> deleteEvent(String eventId) async {
    await _db.child('events/$eventId').remove();
  }

  /// Stream of all UPCOMING events (Explore tab).
  Stream<List<EventModel>> getEventsStream() {
    return _db
        .child('events')
        .orderByChild('status')
        .equalTo('upcoming')
        .onValue
        .map((event) {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return [];

      return (data as Map<dynamic, dynamic>)
          .entries
          .where((e) => e.value is Map)
          .map((e) => EventModel.fromMap(
        e.key.toString(),
        Map<dynamic, dynamic>.from(e.value as Map),
      ))
          .toList()
        ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    });
  }

  /// Stream of ALL events the volunteer has joined, regardless of status.
  /// Used by the My Events tab so completed/ongoing events still appear.
  Stream<List<EventModel>> getJoinedEventsStream(List<String> eventIds) {
    print('getJoinedEventsStream called with IDs: $eventIds');

    if (eventIds.isEmpty) {
      print('Event IDs empty, returning empty list');
      return Stream.value([]);
    }

    return _db.child('events').onValue.map((snapshot) {
      final data = snapshot.snapshot.value;
      print('Raw data from Firebase: $data');

      if (data == null || data is! Map) {
        print('Data is null or not a Map');
        return [];
      }

      final events = (data as Map<dynamic, dynamic>)
          .entries
          .where((e) => eventIds.contains(e.key.toString()) && e.value is Map)
          .map((e) {
        print('Found event: ${e.key}');
        return EventModel.fromMap(
          e.key.toString(),
          Map<dynamic, dynamic>.from(e.value as Map),
        );
      })
          .toList()
        ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

      print('Returning ${events.length} events');
      return events;
    });
  }

  Stream<List<EventModel>> getOrganizerEventsStream(String organizerId) {
    return _db
        .child('events')
        .orderByChild('organizerId')
        .equalTo(organizerId)
        .onValue
        .map((event) {
      final data = event.snapshot.value;
      if (data == null || data is! Map) return [];

      return (data as Map<dynamic, dynamic>)
          .entries
          .where((e) => e.value is Map)
          .map((e) => EventModel.fromMap(
        e.key.toString(),
        Map<dynamic, dynamic>.from(e.value as Map),
      ))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  Future<EventModel?> getEvent(String eventId) async {
    final snapshot = await _db.child('events/$eventId').get();
    if (!snapshot.exists || snapshot.value is! Map) return null;
    return EventModel.fromMap(
      eventId,
      Map<dynamic, dynamic>.from(snapshot.value as Map),
    );
  }

  // ─── Volunteer Actions ───────────────────────────────────
  // Writes to BOTH nodes atomically so they stay in sync:
  //   events/{eventId}/volunteerIds/{uid} = true
  //   users/{uid}/joinedEvents/{eventId}  = true

  Future<void> joinEvent(String eventId, String userId) async {
    await _db.update({
      'events/$eventId/volunteerIds/$userId': true,
      'users/$userId/joinedEvents/$eventId': true,
    });
  }

  Future<void> leaveEvent(String eventId, String userId) async {
    await _db.update({
      'events/$eventId/volunteerIds/$userId': null,
      'users/$userId/joinedEvents/$eventId': null,
    });
  }

  // ─── Users ───────────────────────────────────────────────

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _db.child('users/$uid').update(data);
  }

  Future<UserModel?> getUser(String uid) async {
    final snapshot = await _db.child('users/$uid').get();
    if (!snapshot.exists) return null;
    return UserModel.fromMap(uid, snapshot.value as Map<dynamic, dynamic>);
  }

  /// Fetches full [VolunteerModel] objects for a list of UIDs.
  /// Used by the organizer's volunteer list sheet.
  Future<List<VolunteerModel>> getEventVolunteers(List<String> uids) async {
    final List<VolunteerModel> volunteers = [];
    for (final uid in uids) {
      final snapshot = await _db.child('users/$uid').get();
      if (snapshot.exists && snapshot.value is Map) {
        volunteers.add(VolunteerModel.fromMap(
          uid,
          snapshot.value as Map<dynamic, dynamic>,
        ));
      }
    }
    return volunteers;
  }

  /// Returns lightweight maps (uid, name, email, photoUrl) for the given UIDs.
  /// Backed by [getEventVolunteers] so there is no duplicated Firebase logic.
  Future<List<Map<String, dynamic>>> getUsersByIds(List<String> uids) async {
    if (uids.isEmpty) return [];
    final volunteers = await getEventVolunteers(uids);
    return volunteers
        .map((v) => {
      'uid': v.uid,
      'name': v.name,
      'email': v.email,
      'photoUrl': v.photoUrl,
    })
        .toList();
  }

  // Legacy helper kept for backward compatibility
  Stream<List<EventModel>> getVolunteerEventsStream(List<String> eventIds) {
    return getJoinedEventsStream(eventIds);
  }
}