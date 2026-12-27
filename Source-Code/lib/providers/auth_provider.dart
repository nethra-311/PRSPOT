import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';

/// Manages multi-user login, registration, session persistence, and logout.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  List<AppUser> _users = [];
  AppUser? _currentUser;
  bool _initialized = false;
  String? _errorMessage;

  List<AppUser> get users => List.unmodifiable(_users);
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isInitialized => _initialized;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    _users = await _repository.loadUsers();
    final savedId = _repository.getSavedUserId();
    if (savedId != null) {
      _currentUser = _users.cast<AppUser?>().firstWhere(
            (u) => u?.id == savedId,
            orElse: () => null,
          );
    }
    _initialized = true;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Logs in with either a username (case-insensitive) or mobile number.
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    final normalized = identifier.trim();
    final normalizedLower = normalized.toLowerCase();

    if (normalized.isEmpty || password.isEmpty) {
      _errorMessage = 'Please enter your username/mobile number and password.';
      notifyListeners();
      return false;
    }

    final matched = _users.cast<AppUser?>().firstWhere(
          (u) =>
              u != null &&
              (u.username.toLowerCase() == normalizedLower ||
                  u.mobileNumber == normalized) &&
              u.password == password,
          orElse: () => null,
        );

    if (matched == null) {
      _errorMessage = 'Invalid username/mobile number or password.';
      notifyListeners();
      return false;
    }

    _currentUser = matched;
    _errorMessage = null;
    await _repository.saveCurrentUserId(matched.id);
    notifyListeners();
    return true;
  }

  /// Registers a new user account locally and signs them in.
  Future<bool> register({
    required String displayName,
    required String username,
    required String mobileNumber,
    required String password,
  }) async {
    final cleanName = displayName.trim();
    final cleanUsername = username.trim().toLowerCase();
    final cleanMobile = mobileNumber.trim();

    if (cleanName.isEmpty ||
        cleanUsername.isEmpty ||
        cleanMobile.isEmpty ||
        password.length < 4) {
      _errorMessage =
          'Fill all fields. Password must be at least 4 characters.';
      notifyListeners();
      return false;
    }

    final exists = _users.any(
      (u) =>
          u.username.toLowerCase() == cleanUsername ||
          u.mobileNumber == cleanMobile,
    );
    if (exists) {
      _errorMessage = 'A user with that username or mobile number already exists.';
      notifyListeners();
      return false;
    }

    final newUser = AppUser(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      displayName: cleanName,
      username: cleanUsername,
      mobileNumber: cleanMobile,
      password: password,
      isAdmin: false,
    );

    _users = [..._users, newUser];
    await _repository.saveUsers(_users);
    _currentUser = newUser;
    _errorMessage = null;
    await _repository.saveCurrentUserId(newUser.id);
    notifyListeners();
    return true;
  }

  /// Logs out the current user so another account can sign in.
  Future<void> logout() async {
    _currentUser = null;
    _errorMessage = null;
    await _repository.clearCurrentUserId();
    notifyListeners();
  }
}
