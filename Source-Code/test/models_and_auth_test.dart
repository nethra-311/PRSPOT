import 'package:flutter_test/flutter_test.dart';
import 'package:parkspot/models/parking_slot.dart';
import 'package:parkspot/providers/auth_provider.dart';
import 'package:parkspot/providers/parking_provider.dart';
import 'package:parkspot/repositories/auth_repository.dart';
import 'package:parkspot/repositories/parking_repository.dart';
import 'package:parkspot/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late StorageService storage;
  late AuthProvider auth;
  late ParkingProvider parking;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    storage = StorageService(prefs);
    auth = AuthProvider(AuthRepository(storage));
    parking = ParkingProvider(ParkingRepository(storage));
    await auth.initialize();
    await parking.initialize();
  });

  group('Authentication & multi-user', () {
    test('supports login by username and mobile number, plus logout', () async {
      final okUser = await auth.login(identifier: 'demo', password: 'demo123');
      expect(okUser, isTrue);
      expect(auth.currentUser?.username, 'demo');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);

      final okMobile = await auth.login(
        identifier: '9876543211',
        password: 'user123',
      );
      expect(okMobile, isTrue);
      expect(auth.currentUser?.username, 'nethra');
    });

    test('rejects invalid credentials and duplicate registration', () async {
      expect(
        await auth.login(identifier: 'demo', password: 'wrong'),
        isFalse,
      );
      expect(auth.errorMessage, isNotNull);

      expect(
        await auth.register(
          displayName: 'Duplicate',
          username: 'demo',
          mobileNumber: '9000000099',
          password: 'password123',
        ),
        isFalse,
      );
    });
  });

  group('Search, filters & availability consistency', () {
    test('total slots equal sum of available, occupied, and maintenance', () {
      for (final loc in parking.locations) {
        expect(
          loc.totalSlots,
          loc.availableSlots + loc.occupiedSlots + loc.maintenanceSlots,
        );
      }
      expect(
        parking.totalSlots,
        parking.availableSlots +
            parking.occupiedSlots +
            parking.maintenanceSlots,
      );
    });

    test('filters combine search, status, category, and max hourly charge', () {
      parking.setSearchQuery('gandhipuram');
      expect(parking.filteredLocations.length, 1);
      expect(
        parking.filteredLocations.first.name,
        'Gandhipuram Central Parking',
      );

      parking.resetFilters();
      expect(parking.hasActiveFilters, isFalse);

      parking.setSelectedStatus('Full');
      expect(
        parking.filteredLocations.every((l) => l.availableSlots == 0),
        isTrue,
      );

      parking.resetFilters();
      parking.setSelectedStatus('Available');
      parking.setSelectedCategory('Open Air');
      parking.setMaxHourlyRate(25);
      expect(parking.activeFilterCount, 3);
      expect(parking.filteredLocations.length, 1);
      expect(
        parking.filteredLocations.first.name,
        'Singanallur Bus Stand Lot',
      );

      parking.resetFilters();
      expect(parking.activeFilterCount, 0);
      expect(parking.filteredLocations.length, parking.locations.length);
    });
  });

  group('Booking creation & cancellation', () {
    test('generates reference code, prevents overlap, and frees slot on cancel',
        () async {
      await auth.register(
        displayName: 'Alex Driver',
        username: 'alex',
        mobileNumber: '9000000001',
        password: 'password123',
      );

      final location = parking.locations.first;
      final freeSlot = location.slots.firstWhere((s) => s.isAvailable);
      final beforeFree = location.availableSlots;

      final booking = await parking.bookSlot(
        user: auth.currentUser!,
        locationId: location.id,
        slotId: freeSlot.id,
        durationHours: 3,
        vehicleNumber: 'TN 38 AB 1234',
      );
      expect(booking, isNotNull);
      expect(booking!.referenceCode.startsWith('PS-'), isTrue);
      expect(booking.vehicleNumber, 'TN 38 AB 1234');
      expect(parking.findById(location.id)!.availableSlots, beforeFree - 1);

      // Duplicate overlapping booking is rejected.
      final duplicate = await parking.bookSlot(
        user: auth.currentUser!,
        locationId: location.id,
        slotId: freeSlot.id,
        durationHours: 2,
        vehicleNumber: 'TN 38 CD 5678',
        startTime: booking.startTime.add(const Duration(minutes: 30)),
      );
      expect(duplicate, isNull);
      expect(parking.lastBookingError, isNotNull);

      await parking.cancelBooking(booking.id);
      expect(parking.findById(location.id)!.availableSlots, beforeFree);
    });
  });

  group('Admin location & slot management', () {
    test('CRUD updates coordinates/charges and preserves bookings on delete',
        () async {
      await parking.addLocation(
        name: 'Peelamedu Test Lot',
        address: 'Avinashi Road, Coimbatore',
        latitude: 11.0240,
        longitude: 77.0010,
        hourlyRate: 35,
        totalSlots: 6,
        category: 'Open Air',
      );
      final added = parking.locations.last;
      expect(added.name, 'Peelamedu Test Lot');
      expect(added.category, 'Open Air');

      await auth.login(identifier: 'demo', password: 'demo123');
      final booking = await parking.bookSlot(
        user: auth.currentUser!,
        locationId: added.id,
        slotId: added.slots.first.id,
        durationHours: 2,
        vehicleNumber: 'TN 38 XY 9999',
      );
      expect(booking, isNotNull);

      await parking.updateLocation(
        locationId: added.id,
        name: 'Peelamedu Updated Lot',
        address: 'Avinashi Road, Coimbatore',
        latitude: 11.0255,
        longitude: 77.0025,
        hourlyRate: 45,
        totalSlots: 8,
        category: 'Covered',
      );
      final updated = parking.findById(added.id)!;
      expect(updated.name, 'Peelamedu Updated Lot');
      expect(updated.latitude, 11.0255);
      expect(updated.hourlyRate, 45);
      expect(updated.totalSlots, 8);
      expect(updated.category, 'Covered');

      await parking.deleteLocation(added.id);
      expect(parking.findById(added.id), isNull);
      expect(
        parking.allBookings.any((b) => b.id == booking!.id),
        isTrue,
      );
    });

    test('validates slot add/update/remove and prevents booking maintenance slot',
        () async {
      final loc = parking.locations.first;
      final errAdd = await parking.addSlot(
        locationId: loc.id,
        label: 'EX-01',
        vehicleType: 'Car',
        status: SlotStatus.maintenance,
      );
      expect(errAdd, isNull);

      final errDup = await parking.addSlot(
        locationId: loc.id,
        label: 'ex-01',
        vehicleType: 'Bike',
      );
      expect(errDup, isNotNull);

      final addedSlot = parking
          .findById(loc.id)!
          .slots
          .firstWhere((s) => s.label == 'EX-01');
      await auth.login(identifier: 'demo', password: 'demo123');
      final blocked = await parking.bookSlot(
        user: auth.currentUser!,
        locationId: loc.id,
        slotId: addedSlot.id,
        durationHours: 1,
        vehicleNumber: 'TN 38 AA 1111',
      );
      expect(blocked, isNull);

      final removeErr = await parking.removeSlot(
        locationId: loc.id,
        slotId: addedSlot.id,
      );
      expect(removeErr, isNull);
    });
  });

  group('Offline persistence & backup', () {
    test('persists changes across provider restart and validates JSON backup',
        () async {
      await auth.login(identifier: 'demo', password: 'demo123');
      final loc = parking.locations.first;
      final slot = loc.slots.firstWhere((s) => s.isAvailable);
      final booking = await parking.bookSlot(
        user: auth.currentUser!,
        locationId: loc.id,
        slotId: slot.id,
        durationHours: 2,
        vehicleNumber: 'TN 38 ZZ 4321',
      );
      expect(booking, isNotNull);

      // Simulate app restart with fresh provider instances.
      final restartedAuth = AuthProvider(AuthRepository(StorageService(prefs)));
      final restartedParking =
          ParkingProvider(ParkingRepository(StorageService(prefs)));
      await restartedAuth.initialize();
      await restartedParking.initialize();

      expect(restartedAuth.currentUser?.username, 'demo');
      expect(
        restartedParking.allBookings.any((b) => b.id == booking!.id),
        isTrue,
      );

      final jsonBackup = restartedParking.exportBackupJson();
      expect(jsonBackup.contains('"schemaVersion": 1'), isTrue);
      expect(await restartedParking.restoreBackupJson('{bad json'), isNotNull);
      expect(await restartedParking.restoreBackupJson(jsonBackup), isNull);
      expect(restartedParking.locations.length, 6);
    });
  });
}
