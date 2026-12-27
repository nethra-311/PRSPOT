import 'dart:convert';

import '../constants/app_constants.dart';
import '../models/booking.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../services/storage_service.dart';

/// Parsed backup snapshot containing parking locations and booking records.
class ParkingBackupData {
  const ParkingBackupData({
    required this.locations,
    required this.bookings,
  });

  final List<ParkingLocation> locations;
  final List<Booking> bookings;
}

/// Persists parking locations, slots, and user bookings locally.
class ParkingRepository {
  ParkingRepository(this._storage);

  static const int backupSchemaVersion = 1;

  final StorageService _storage;

  static List<ParkingSlot> buildSlots({
    required String prefix,
    required int total,
    required int occupiedCount,
  }) {
    return List.generate(total, (index) {
      final number = (index + 1).toString().padLeft(2, '0');
      return ParkingSlot(
        id: '${prefix}_$number',
        label: '$prefix-$number',
        isOccupied: index < occupiedCount,
        vehicleType: index % 4 == 3 ? 'Bike' : 'Car',
      );
    });
  }

  static List<ParkingLocation> defaultLocations() {
    return [
      ParkingLocation(
        id: 'loc_gandhipuram',
        name: 'Gandhipuram Central Parking',
        address: 'Cross Cut Road, Gandhipuram, Coimbatore',
        latitude: 11.0183,
        longitude: 76.9685,
        hourlyRate: 40,
        category: 'Covered',
        description: 'Covered multi-level parking near Gandhipuram bus stand.',
        slots: buildSlots(prefix: 'GP', total: 12, occupiedCount: 5),
      ),
      ParkingLocation(
        id: 'loc_brookefields',
        name: 'Brookefields Plaza Parking',
        address: 'Dr. Krishnasamy Mudaliar Rd, Coimbatore',
        latitude: 11.0089,
        longitude: 76.9600,
        hourlyRate: 50,
        category: 'Basement',
        description: 'Basement mall parking with CCTV and wide bays.',
        slots: buildSlots(prefix: 'BF', total: 16, occupiedCount: 6),
      ),
      ParkingLocation(
        id: 'loc_rspuram',
        name: 'RS Puram Market Lot',
        address: 'DB Road, RS Puram, Coimbatore',
        latitude: 11.0095,
        longitude: 76.9488,
        hourlyRate: 30,
        category: 'Open Air',
        description: 'Open-air parking ideal for shopping & restaurants.',
        slots: buildSlots(prefix: 'RS', total: 10, occupiedCount: 8),
      ),
      ParkingLocation(
        id: 'loc_junction',
        name: 'Coimbatore Junction Deck',
        address: 'State Bank Road, Gopalapuram, Coimbatore',
        latitude: 10.9968,
        longitude: 76.9668,
        hourlyRate: 25,
        category: 'Covered',
        description: '24/7 commuter parking beside the railway station.',
        slots: buildSlots(prefix: 'CJ', total: 8, occupiedCount: 8),
      ),
      ParkingLocation(
        id: 'loc_tidelpark',
        name: 'Tidel Park Hub',
        address: 'ELCOSEZ, Peelamedu, Coimbatore',
        latitude: 11.0282,
        longitude: 77.0229,
        hourlyRate: 45,
        category: 'Hub',
        description: 'Security-monitored parking along Avinashi Road.',
        slots: buildSlots(prefix: 'TP', total: 14, occupiedCount: 4),
      ),
      ParkingLocation(
        id: 'loc_singanallur',
        name: 'Singanallur Bus Stand Lot',
        address: 'Trichy Road, Singanallur, Coimbatore',
        latitude: 11.0012,
        longitude: 77.0289,
        hourlyRate: 20,
        category: 'Open Air',
        description: 'Affordable surface lot near Trichy Road junction.',
        slots: buildSlots(prefix: 'SN', total: 10, occupiedCount: 3),
      ),
    ];
  }

  Future<List<ParkingLocation>> loadLocations() async {
    final raw = _storage.getJsonList(AppConstants.locationsStorageKey);
    if (raw.isEmpty) {
      final defaults = defaultLocations();
      await saveLocations(defaults);
      return defaults;
    }

    final parsed = <ParkingLocation>[];
    for (final item in raw) {
      try {
        final location = ParkingLocation.fromJson(item);
        if (location.name.trim().isNotEmpty &&
            location.latitude >= -90 &&
            location.latitude <= 90 &&
            location.longitude >= -180 &&
            location.longitude <= 180) {
          parsed.add(location);
        }
      } catch (_) {
        // Skip invalid/corrupted records without losing valid data.
      }
    }

    if (parsed.isEmpty) {
      final defaults = defaultLocations();
      await saveLocations(defaults);
      return defaults;
    }
    return parsed;
  }

  Future<bool> saveLocations(List<ParkingLocation> locations) {
    return _storage.setJsonList(
      AppConstants.locationsStorageKey,
      locations.map((l) => l.toJson()).toList(),
    );
  }

  Future<List<Booking>> loadBookings() async {
    final raw = _storage.getJsonList(AppConstants.bookingsStorageKey);
    final parsed = <Booking>[];
    for (final item in raw) {
      try {
        parsed.add(Booking.fromJson(item));
      } catch (_) {
        // Skip malformed booking entries so remaining history loads safely.
      }
    }
    return parsed;
  }

  Future<bool> saveBookings(List<Booking> bookings) {
    return _storage.setJsonList(
      AppConstants.bookingsStorageKey,
      bookings.map((b) => b.toJson()).toList(),
    );
  }

  /// Exports all locations and bookings as a formatted, versioned JSON backup.
  String exportBackupJson({
    required List<ParkingLocation> locations,
    required List<Booking> bookings,
  }) {
    final payload = {
      'app': AppConstants.appName,
      'schemaVersion': backupSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'locations': locations.map((l) => l.toJson()).toList(),
      'bookings': bookings.map((b) => b.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Validates and parses a JSON backup string exported by [exportBackupJson].
  ParkingBackupData parseBackupJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup JSON must be an object.');
    }

    final rawLocations = decoded['locations'];
    final rawBookings = decoded['bookings'];
    if (rawLocations is! List<dynamic> || rawBookings is! List<dynamic>) {
      throw const FormatException(
        'Backup must contain "locations" and "bookings" arrays.',
      );
    }

    final locations = rawLocations
        .map((item) => ParkingLocation.fromJson(item as Map<String, dynamic>))
        .toList();
    final bookings = rawBookings
        .map((item) => Booking.fromJson(item as Map<String, dynamic>))
        .toList();

    if (locations.isEmpty) {
      throw const FormatException(
        'Backup must include at least one parking location.',
      );
    }

    return ParkingBackupData(locations: locations, bookings: bookings);
  }
}
