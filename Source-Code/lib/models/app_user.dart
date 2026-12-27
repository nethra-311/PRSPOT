/// Represents a user account in ParkSpot.
///
/// Supports login using either [username] or [mobileNumber].
class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    required this.username,
    required this.mobileNumber,
    required this.password,
    this.isAdmin = false,
  });

  final String id;
  final String displayName;
  final String username;
  final String mobileNumber;

  /// Stored locally for demo multi-user login only.
  /// Replace with server-side salted hashing in production.
  final String password;
  final bool isAdmin;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'username': username,
      'mobileNumber': mobileNumber,
      'password': password,
      'isAdmin': isAdmin,
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      username: json['username'] as String,
      mobileNumber: json['mobileNumber'] as String,
      password: json['password'] as String,
      isAdmin: (json['isAdmin'] as bool?) ?? false,
    );
  }
}
