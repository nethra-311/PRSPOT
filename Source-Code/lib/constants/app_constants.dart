/// Application-wide constants for ParkSpot.
class AppConstants {
  AppConstants._();

  static const String appName = 'ParkSpot';
  static const String appTagline = 'Find Parking. Save Time. Park Smart!';
  static const String packageName = 'com.example.parkspot';

  // SharedPreferences storage keys.
  static const String usersStorageKey = 'parkspot_users_v1';
  static const String currentUserIdKey = 'parkspot_current_user_id_v1';
  static const String locationsStorageKey = 'parkspot_locations_v2';
  static const String bookingsStorageKey = 'parkspot_bookings_v1';

  // OpenStreetMap tile configuration (Coimbatore, Tamil Nadu center).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const double defaultMapLat = 11.0168;
  static const double defaultMapLng = 76.9558;
  static const double defaultMapZoom = 12.6;
  static const double minMapZoom = 10.0;
  static const double maxMapZoom = 18.0;

  // Booking defaults.
  static const List<int> bookingDurationsHours = [1, 2, 3, 4, 6, 8, 12];
  static const String currencySymbol = '₹';

  // Supported filter options.
  static const List<String> availabilityStatuses = [
    'Available',
    'Limited',
    'Full',
  ];
  static const List<String> parkingCategories = [
    'Covered',
    'Open Air',
    'Basement',
    'Hub',
  ];
  static const List<double> maxRateFilterOptions = [30, 40, 50];
}
