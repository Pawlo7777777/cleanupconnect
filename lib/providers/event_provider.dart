import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../providers/auth_provider.dart';
import '../services/database_service.dart';
import '../services/cloudinary_service.dart';
import '../services/notification_service.dart';
import '../models/event_model.dart';

class EventProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final CloudinaryService _cloudinary = CloudinaryService();
  final NotificationService _notificationService = NotificationService();

  AuthProvider? _authProvider;
  StreamSubscription? _joinedEventsSubscription;
  List<EventModel> _events = [];
  List<EventModel> _organizerEvents = [];
  List<EventModel> _joinedEvents = [];
  bool _isLoading = false;
  bool _isJoinedLoading = false;
  String? _errorMessage;

  List<EventModel> get events => _events;
  List<EventModel> get organizerEvents => _organizerEvents;
  List<EventModel> get joinedEvents => _joinedEvents;
  bool get isLoading => _isLoading;
  bool get isJoinedLoading => _isJoinedLoading;
  String? get errorMessage => _errorMessage;

  void setAuthProvider(AuthProvider auth) {
    _authProvider = auth;
  }

  // ── Upcoming events (Explore tab) ─────────────────────────────────────────

  void listenToEvents() {
    _db.getEventsStream().listen((events) {
      _events = events;
      _autoCompleteEvents(); // Auto-complete events when loading
      notifyListeners();
    }, onError: (e) {
      _errorMessage = 'Failed to load events.';
      notifyListeners();
    });
  }

  // ── Joined events (My Events tab) ─────────────────────────────────────────

  void listenToJoinedEvents(List<String> eventIds) {
    _joinedEventsSubscription?.cancel();

    if (eventIds.isEmpty) {
      _joinedEvents = [];
      _isJoinedLoading = false;
      notifyListeners();
      return;
    }

    _isJoinedLoading = true;
    notifyListeners();

    _joinedEventsSubscription =
        _db.getJoinedEventsStream(eventIds).listen((events) {
          _joinedEvents = events;
          _autoCompleteEventsForList(_joinedEvents); // Auto-complete joined events
          _isJoinedLoading = false;
          notifyListeners();
        }, onError: (e) {
          print('Error loading joined events: $e');
          _errorMessage = 'Failed to load your events.';
          _isJoinedLoading = false;
          notifyListeners();
        });
  }

  // ── Organizer events ──────────────────────────────────────────────────────

  void listenToOrganizerEvents(String organizerId) {
    _db.getOrganizerEventsStream(organizerId).listen((events) {
      _organizerEvents = events;
      _autoCompleteEventsForList(_organizerEvents); // Auto-complete organizer events
      notifyListeners();
    }, onError: (e) {
      _errorMessage = 'Failed to load your events.';
      notifyListeners();
    });
  }

  // ── Auto-complete events ──────────────────────────────────────────────────

  /// Checks all events and auto-completes those where the event date has passed
  Future<void> _autoCompleteEvents() async {
    await _autoCompleteEventsForList(_events);
  }

  /// Auto-completes events in a given list where the event date has passed
  Future<void> _autoCompleteEventsForList(List<EventModel> eventList) async {
    final now = DateTime.now();
    final eventsToComplete = <EventModel>[];

    for (final event in eventList) {
      // Check if event is not already completed/cancelled and has passed its date
      if ((event.status == 'upcoming' || event.status == 'ongoing') &&
          event.eventDate.isBefore(now)) {
        eventsToComplete.add(event);
      }
    }

    // Auto-complete each event
    for (final event in eventsToComplete) {
      await autoCompleteEvent(event.id);
    }
  }

  /// Marks a specific event as completed
  Future<bool> autoCompleteEvent(String eventId) async {
    try {
      final event = await _db.getEvent(eventId);
      if (event == null) return false;

      // Only auto-complete if the event has passed and it's not already completed/cancelled
      if (event.eventDate.isBefore(DateTime.now()) &&
          (event.status == 'upcoming' || event.status == 'ongoing')) {

        await _db.updateEvent(eventId, {'status': 'completed'});

        // Update local lists
        final index = _events.indexWhere((e) => e.id == eventId);
        if (index != -1) {
          _events[index] = _events[index].copyWith(status: 'completed');
        }

        final organizerIndex = _organizerEvents.indexWhere((e) => e.id == eventId);
        if (organizerIndex != -1) {
          _organizerEvents[organizerIndex] = _organizerEvents[organizerIndex].copyWith(status: 'completed');
        }

        final joinedIndex = _joinedEvents.indexWhere((e) => e.id == eventId);
        if (joinedIndex != -1) {
          _joinedEvents[joinedIndex] = _joinedEvents[joinedIndex].copyWith(status: 'completed');
        }

        // Send notification to organizer that event has been completed
        final notification = NotificationModel(
          id: '',
          userId: event.organizerId,
          eventId: eventId,
          type: NotificationType.eventCompleted,
          title: 'Event Completed! ✅',
          body: 'Your event "${event.title}" has been automatically completed as the event date has passed.',
          createdAt: DateTime.now(),
          isRead: false,
        );
        await _notificationService.createNotification(notification);

        // Optional: Notify all volunteers
        for (final volunteerId in event.volunteerList) {
          final volunteerNotification = NotificationModel(
            id: '',
            userId: volunteerId,
            eventId: eventId,
            type: NotificationType.eventCompleted,
            title: 'Event Completed! ✅',
            body: 'The event "${event.title}" you volunteered for has been completed. Thank you for your service!',
            createdAt: DateTime.now(),
            isRead: false,
          );
          await _notificationService.createNotification(volunteerNotification);
        }

        notifyListeners();
        return true;
      }

      return false;
    } catch (e) {
      print('Error auto-completing event: $e');
      _errorMessage = 'Failed to auto-complete event: $e';
      notifyListeners();
      return false;
    }
  }

  /// Manually mark an event as completed (for organizers)
  Future<bool> markEventAsCompleted(String eventId) async {
    try {
      final event = await _db.getEvent(eventId);
      if (event == null) return false;

      if (event.status == 'cancelled') {
        _errorMessage = 'Cannot complete a cancelled event';
        notifyListeners();
        return false;
      }

      await _db.updateEvent(eventId, {'status': 'completed'});

      // Update local lists
      final index = _events.indexWhere((e) => e.id == eventId);
      if (index != -1) {
        _events[index] = _events[index].copyWith(status: 'completed');
      }

      final organizerIndex = _organizerEvents.indexWhere((e) => e.id == eventId);
      if (organizerIndex != -1) {
        _organizerEvents[organizerIndex] = _organizerEvents[organizerIndex].copyWith(status: 'completed');
      }

      final joinedIndex = _joinedEvents.indexWhere((e) => e.id == eventId);
      if (joinedIndex != -1) {
        _joinedEvents[joinedIndex] = _joinedEvents[joinedIndex].copyWith(status: 'completed');
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to mark event as completed: $e';
      notifyListeners();
      return false;
    }
  }

  /// Cancel an event (only for organizers)
  Future<bool> cancelEvent(String eventId) async {
    try {
      final event = await _db.getEvent(eventId);
      if (event == null) return false;

      if (event.status == 'completed') {
        _errorMessage = 'Cannot cancel a completed event';
        notifyListeners();
        return false;
      }

      await _db.updateEvent(eventId, {'status': 'cancelled'});

      // Update local lists
      final index = _events.indexWhere((e) => e.id == eventId);
      if (index != -1) {
        _events[index] = _events[index].copyWith(status: 'cancelled');
      }

      final organizerIndex = _organizerEvents.indexWhere((e) => e.id == eventId);
      if (organizerIndex != -1) {
        _organizerEvents[organizerIndex] = _organizerEvents[organizerIndex].copyWith(status: 'cancelled');
      }

      final joinedIndex = _joinedEvents.indexWhere((e) => e.id == eventId);
      if (joinedIndex != -1) {
        _joinedEvents[joinedIndex] = _joinedEvents[joinedIndex].copyWith(status: 'cancelled');
      }

      // Notify all volunteers that event is cancelled
      for (final volunteerId in event.volunteerList) {
        final notification = NotificationModel(
          id: '',
          userId: volunteerId,
          eventId: eventId,
          type: NotificationType.eventCancelled,
          title: 'Event Cancelled ❌',
          body: 'The event "${event.title}" has been cancelled. Please check for updates.',
          createdAt: DateTime.now(),
          isRead: false,
        );
        await _notificationService.createNotification(notification);
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to cancel event: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get events by status
  List<EventModel> getEventsByStatus(String status) {
    return _events.where((event) => event.status == status).toList();
  }

  /// Get completed events
  List<EventModel> getCompletedEvents() {
    return _events.where((event) => event.status == 'completed').toList();
  }

  /// Get active/upcoming events
  List<EventModel> getActiveEvents() {
    return _events.where((event) => event.status == 'upcoming' || event.status == 'ongoing').toList();
  }

  /// Check if an event should be completed and complete it if necessary
  Future<bool> checkAndCompleteEvent(String eventId) async {
    final event = _events.firstWhere(
            (e) => e.id == eventId,
        orElse: () => _joinedEvents.firstWhere(
                (e) => e.id == eventId,
            orElse: () => _organizerEvents.firstWhere(
                    (e) => e.id == eventId,
                orElse: () => throw Exception('Event not found')
            )
        )
    );

    if (event.eventDate.isBefore(DateTime.now()) &&
        (event.status == 'upcoming' || event.status == 'ongoing')) {
      return await autoCompleteEvent(eventId);
    }

    return false;
  }

  // ── Volunteers ────────────────────────────────────────────────────────────

  /// Fetches user profile data for a list of volunteer UIDs.
  /// Returns a list of maps with keys: uid, name, email, photoUrl.
  Future<List<Map<String, dynamic>>> getVolunteers(
      List<String> volunteerIds) async {
    if (volunteerIds.isEmpty) return [];
    try {
      return await _db.getUsersByIds(volunteerIds);
    } catch (e) {
      _errorMessage = 'Failed to load volunteers: $e';
      notifyListeners();
      return [];
    }
  }

  // ── CRUD ──────────────────────────────────────────────────────────────────

  Future<bool> createEvent({
    required EventModel event,
    File? imageFile,
  }) async {
    _setLoading(true);
    try {
      String? photoUrl;
      if (imageFile != null) {
        photoUrl = await _cloudinary.uploadImage(imageFile);
      }
      final eventWithPhoto =
      photoUrl != null ? event.copyWith(photoUrl: photoUrl) : event;
      await _db.createEvent(eventWithPhoto);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to create event: $e';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateEvent(
      String eventId,
      Map<String, dynamic> data, {
        File? imageFile,
      }) async {
    _setLoading(true);
    try {
      if (imageFile != null) {
        final photoUrl = await _cloudinary.uploadImage(imageFile);
        if (photoUrl != null) data['photoUrl'] = photoUrl;
      }
      await _db.updateEvent(eventId, data);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update event: $e';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> deleteEvent(String eventId) async {
    _setLoading(true);
    try {
      await _db.deleteEvent(eventId);
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete event: $e';
      _setLoading(false);
      return false;
    }
  }

  // ── Join / Leave ──────────────────────────────────────────────────────────

  Future<bool> joinEvent(String eventId, String userId) async {
    print('Joining event: $eventId for user: $userId');
    try {
      // Check if event is still available for joining
      final event = await _db.getEvent(eventId);
      if (event == null) {
        _errorMessage = 'Event not found';
        return false;
      }

      if (event.status == 'completed') {
        _errorMessage = 'Cannot join a completed event';
        return false;
      }

      if (event.status == 'cancelled') {
        _errorMessage = 'Cannot join a cancelled event';
        return false;
      }

      if (event.isFull) {
        _errorMessage = 'Event is full';
        return false;
      }

      await _db.joinEvent(eventId, userId);
      print('Join successful');

      final notification = NotificationModel(
        id: '',
        userId: userId,
        relatedUserId: event.organizerId,
        eventId: eventId,
        type: NotificationType.eventJoined,
        title: 'Successfully Joined! 🎉',
        body:
        'You have joined "${event.title}". Get ready to make a difference!',
        createdAt: DateTime.now(),
        isRead: false,
      );
      await _notificationService.createNotification(notification);

      final organizerNotification = NotificationModel(
        id: '',
        userId: event.organizerId,
        relatedUserId: userId,
        eventId: eventId,
        type: NotificationType.volunteerJoined,
        title: 'New Volunteer! 🙌',
        body:
        'Someone just joined your event "${event.title}". Current volunteers: ${event.volunteerCount + 1}/${event.maxVolunteers}',
        createdAt: DateTime.now(),
        isRead: false,
      );
      await _notificationService.createNotification(organizerNotification);

      final idx = _events.indexWhere((e) => e.id == eventId);
      if (idx != -1) {
        _events[idx] = _events[idx].withVolunteer(userId);
      }

      if (_authProvider?.user != null) {
        final updatedUser = _authProvider!.user!.withJoinedEvent(eventId);
        _authProvider!.updateLocalUser(updatedUser);
        listenToJoinedEvents(updatedUser.joinedEventIds);
      }

      notifyListeners();
      return true;
    } catch (e) {
      print('Join failed: $e');
      _errorMessage = 'Failed to join event: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> leaveEvent(String eventId, String userId) async {
    try {
      final event = await _db.getEvent(eventId);
      if (event == null) return false;

      if (event.status == 'completed') {
        _errorMessage = 'Cannot leave a completed event';
        return false;
      }

      await _db.leaveEvent(eventId, userId);

      final notification = NotificationModel(
        id: '',
        userId: userId,
        relatedUserId: event.organizerId,
        eventId: eventId,
        type: NotificationType.volunteerLeft,
        title: 'Left Event',
        body:
        'You have left "${event.title}". We hope to see you at future events!',
        createdAt: DateTime.now(),
        isRead: false,
      );
      await _notificationService.createNotification(notification);

      final organizerNotification = NotificationModel(
        id: '',
        userId: event.organizerId,
        relatedUserId: userId,
        eventId: eventId,
        type: NotificationType.volunteerLeft,
        title: 'Volunteer Left',
        body:
        'A volunteer has left "${event.title}". Current volunteers: ${event.volunteerCount - 1}/${event.maxVolunteers}',
        createdAt: DateTime.now(),
        isRead: false,
      );
      await _notificationService.createNotification(organizerNotification);

      final idx = _events.indexWhere((e) => e.id == eventId);
      if (idx != -1) {
        _events[idx] = _events[idx].withoutVolunteer(userId);
      }

      _joinedEvents.removeWhere((e) => e.id == eventId);

      if (_authProvider?.user != null) {
        final updatedUser = _authProvider!.user!.withoutJoinedEvent(eventId);
        _authProvider!.updateLocalUser(updatedUser);
        listenToJoinedEvents(updatedUser.joinedEventIds);
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to leave event: $e';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _joinedEventsSubscription?.cancel();
    super.dispose();
  }
}