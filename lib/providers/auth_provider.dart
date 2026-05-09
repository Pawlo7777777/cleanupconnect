import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isOrganizer => _user?.role == 'organizer';
  bool get isVolunteer => _user?.role == 'volunteer';

  AuthProvider() {
    _init();
  }

  void _init() {
    _authService.authStateChanges.listen((firebaseUser) async {
      // Skip if provider already handled this auth event
      if (firebaseUser != null && _status == AuthStatus.authenticated &&
          _user?.uid == firebaseUser.uid) {
        return;
      }

      if (firebaseUser == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
        notifyListeners();
        return;
      }

      UserModel? userData = await _authService.getUserData(firebaseUser.uid);
      if (userData == null) {
        await Future.delayed(const Duration(milliseconds: 500));
        userData = await _authService.getUserData(firebaseUser.uid);
      }

      if (userData != null) {
        _user = userData;
        _status = AuthStatus.authenticated;
      } else {
        _status = AuthStatus.unauthenticated;
      }
      notifyListeners();
    });
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    _setLoading();
    try {
      final user = await _authService.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
      if (user != null) {
        _user = user;
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading();
    try {
      final user = await _authService.signIn(email: email, password: password);
      if (user != null) {
        _user = user;
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void updateLocalUser(UserModel user) {
    _user = user;
    notifyListeners();
  }
  Future<bool> updateProfile({
    required String name,
    String? photoUrl,
  }) async {
    try {
      final success = await _authService.updateProfile(
        name: name,
        photoUrl: photoUrl,
      );

      if (success && _user != null) {
        // Update local user model
        _user = _user!.copyWith(
          name: name,
          photoUrl: photoUrl,
        );
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  Future<bool> updatePhotoUrl(String photoUrl) async {
    try {
      final success = await _authService.updatePhotoUrl(photoUrl);

      if (success && _user != null) {
        _user = _user!.copyWith(photoUrl: photoUrl);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _status = AuthStatus.error;
    _errorMessage = message;
    notifyListeners();
  }
}