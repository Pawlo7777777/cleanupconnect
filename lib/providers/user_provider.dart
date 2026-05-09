import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/database_service.dart';
import '../services/cloudinary_service.dart';
import '../models/user_model.dart';
import '../models/volunteer_model.dart';

class UserProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final CloudinaryService _cloudinary = CloudinaryService();

  List<VolunteerModel> _eventVolunteers = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<VolunteerModel> get eventVolunteers => _eventVolunteers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Update user profile
  Future<bool> updateProfile(
      UserModel user, {
        String? newName,
        File? profileImage,
      }) async {
    _setLoading(true);
    try {
      final Map<String, dynamic> updates = {};

      if (newName != null && newName.isNotEmpty) {
        updates['name'] = newName;
      }

      if (profileImage != null) {
        final photoUrl = await _cloudinary.uploadProfilePhoto(
          profileImage,
          user.uid,
        );
        if (photoUrl != null) updates['photoUrl'] = photoUrl;
      }

      if (updates.isNotEmpty) {
        await _db.updateUser(user.uid, updates);
      }

      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile: $e';
      _setLoading(false);
      return false;
    }
  }

  // Load volunteers for an event
  Future<void> loadEventVolunteers(List<String> uids) async {
    _setLoading(true);
    try {
      _eventVolunteers = await _db.getEventVolunteers(uids);
      _setLoading(false);
    } catch (e) {
      _errorMessage = 'Failed to load volunteers.';
      _setLoading(false);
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
}