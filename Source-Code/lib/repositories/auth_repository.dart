import '../constants/app_constants.dart';
import '../models/app_user.dart';
import '../services/storage_service.dart';

/// Persists and authenticates ParkSpot user accounts locally.
class AuthRepository {
  AuthRepository(this._storage);

  final StorageService _storage;

  static const List<AppUser> defaultUsers = [
    AppUser(
      id: 'u_demo',
      displayName: 'Demo Driver',
      username: 'demo',
      mobileNumber: '9876543210',
      password: 'demo123',
      isAdmin: false,
    ),
    AppUser(
      id: 'u_driver2',
      displayName: 'Nethra R',
      username: 'nethra',
      mobileNumber: '9876543211',
      password: 'user123',
      isAdmin: false,
    ),
    AppUser(
      id: 'u_admin',
      displayName: 'ParkSpot Admin',
      username: 'admin',
      mobileNumber: '9999999999',
      password: 'admin123',
      isAdmin: true,
    ),
  ];

  Future<List<AppUser>> loadUsers() async {
    final raw = _storage.getJsonList(AppConstants.usersStorageKey);
    if (raw.isEmpty) {
      await saveUsers(defaultUsers);
      return List<AppUser>.from(defaultUsers);
    }
    return raw.map(AppUser.fromJson).toList();
  }

  Future<void> saveUsers(List<AppUser> users) async {
    await _storage.setJsonList(
      AppConstants.usersStorageKey,
      users.map((u) => u.toJson()).toList(),
    );
  }

  String? getSavedUserId() => _storage.getString(AppConstants.currentUserIdKey);

  Future<void> saveCurrentUserId(String userId) async {
    await _storage.setString(AppConstants.currentUserIdKey, userId);
  }

  Future<void> clearCurrentUserId() async {
    await _storage.remove(AppConstants.currentUserIdKey);
  }
}
