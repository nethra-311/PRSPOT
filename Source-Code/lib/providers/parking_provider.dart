import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/parking_location.dart';
import '../models/parking_slot.dart';
import '../repositories/parking_repository.dart';

/// Holds parking locations, search/filter state, bookings, and admin mutations.
class ParkingProvider extends ChangeNotifier {
  ParkingProvider(this._repository);

  final ParkingRepository _repository;

  List<ParkingLocation> _locations = [];
  List<Booking> _bookings = [];
  bool _initialized = false;

  // Search and filter state shared by both Availability and Map screens.
  String _searchQuery = '';
  String? _selectedStatus;
  String? _selectedCategory;
  double? _maxHourlyRate;
  String? _lastBookingError;

  bool get isInitialized => _initialized;
  String get searchQuery => _searchQuery;
  String? get selectedStatus => _selectedStatus;
  String? get selectedCategory => _selectedCategory;
  double? get maxHourlyRate => _maxHourlyRate;
  String? get lastBookingError => _lastBookingError;

  int get activeFilterCount {
    var count = 0;
    if (_searchQuery.trim().isNotEmpty) count++;
    if (_selectedStatus != null) count++;
    if (_selectedCategory != null) count++;
    if (_maxHourlyRate != null) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  List<ParkingLocation> get locations => List.unmodifiable(_locations);
  List<Booking> get allBookings => List.unmodifiable(_bookings);

  int get totalSlots =>
      _locations.fold(0, (sum, loc) => sum + loc.totalSlots);
  int get availableSlots =>
      _locations.fold(0, (sum, loc) => sum + loc.availableSlots);
  int get occupiedSlots =>
      _locations.fold(0, (sum, loc) => sum + loc.occupiedSlots);
  int get maintenanceSlots =>
      _locations.fold(0, (sum, loc) => sum + loc.maintenanceSlots);

  List<ParkingLocation> get filteredLocations {
    final query = _searchQuery.trim().toLowerCase();
    return _locations.where((loc) {
      if (query.isNotEmpty &&
          !loc.name.toLowerCase().contains(query) &&
          !loc.address.toLowerCase().contains(query)) {
        return false;
      }
      if (_selectedStatus != null &&
          loc.availabilityStatus != _selectedStatus) {
        return false;
      }
      if (_selectedCategory != null && loc.category != _selectedCategory) {
        return false;
      }
      if (_maxHourlyRate != null && loc.hourlyRate > _maxHourlyRate!) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> initialize() async {
    _locations = await _repository.loadLocations();
    _bookings = await _repository.loadBookings();
    _initialized = true;
    notifyListeners();
  }

  ParkingLocation? findById(String id) {
    for (final loc in _locations) {
      if (loc.id == id) return loc;
    }
    return null;
  }

  List<Booking> bookingsForUser(AppUser user) {
    if (user.isAdmin) {
      return List<Booking>.from(_bookings);
    }
    return _bookings.where((b) => b.userId == user.id).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedStatus(String? status) {
    _selectedStatus = status;
    notifyListeners();
  }

  void setSelectedCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setMaxHourlyRate(double? maxRate) {
    _maxHourlyRate = maxRate;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedStatus = null;
    _selectedCategory = null;
    _maxHourlyRate = null;
    notifyListeners();
  }

  /// Checks whether an active booking overlaps `[startTime, endTime)` for a slot.
  bool hasOverlappingBooking({
    required String locationId,
    required String slotId,
    required DateTime startTime,
    required DateTime endTime,
  }) {
    return _bookings.any(
      (booking) =>
          booking.locationId == locationId &&
          booking.slotId == slotId &&
          booking.overlapsWith(startTime, endTime),
    );
  }

  String _generateReferenceCode(DateTime now) {
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final suffix = (1000 + Random().nextInt(9000)).toString();
    final candidate = 'PS-$yy$mm$dd-$suffix';
    if (_bookings.any((b) => b.referenceCode == candidate)) {
      return 'PS-$yy$mm$dd-${now.microsecondsSinceEpoch % 10000}';
    }
    return candidate;
  }

  Future<Booking?> bookSlot({
    required AppUser user,
    required String locationId,
    required String slotId,
    required int durationHours,
    String vehicleNumber = 'TN 38 AB 0000',
    DateTime? startTime,
  }) async {
    _lastBookingError = null;
    final cleanVehicle = vehicleNumber.trim().toUpperCase();
    if (cleanVehicle.isEmpty) {
      _lastBookingError = 'Please enter a valid vehicle number.';
      notifyListeners();
      return null;
    }

    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) {
      _lastBookingError = 'Parking location not found.';
      notifyListeners();
      return null;
    }

    final location = _locations[locIndex];
    final slotIndex = location.slots.indexWhere((s) => s.id == slotId);
    if (slotIndex == -1) {
      _lastBookingError = 'Selected parking slot was not found.';
      notifyListeners();
      return null;
    }

    final slot = location.slots[slotIndex];
    if (!slot.isAvailable) {
      _lastBookingError = slot.status == SlotStatus.maintenance
          ? 'Slot ${slot.label} is under maintenance and unavailable.'
          : 'Slot ${slot.label} is already occupied. Please select another.';
      notifyListeners();
      return null;
    }

    final now = DateTime.now();
    final bookingStart = startTime ?? now;
    final bookingEnd = bookingStart.add(Duration(hours: durationHours));

    if (hasOverlappingBooking(
      locationId: location.id,
      slotId: slot.id,
      startTime: bookingStart,
      endTime: bookingEnd,
    )) {
      _lastBookingError =
          'Slot ${slot.label} already has an overlapping booking for this time.';
      notifyListeners();
      return null;
    }

    final updatedSlots = List.of(location.slots);
    updatedSlots[slotIndex] = slot.copyWith(status: SlotStatus.occupied);

    final updatedLocation = location.copyWith(slots: updatedSlots);
    _locations = List.of(_locations);
    _locations[locIndex] = updatedLocation;

    final booking = Booking(
      id: 'bk_${now.microsecondsSinceEpoch}',
      referenceCode: _generateReferenceCode(now),
      userId: user.id,
      userName: user.displayName,
      vehicleNumber: cleanVehicle,
      locationId: location.id,
      locationName: location.name,
      slotId: slot.id,
      slotLabel: slot.label,
      durationHours: durationHours,
      hourlyRate: location.hourlyRate,
      totalCost: location.hourlyRate * durationHours,
      bookedAt: now,
      startTime: bookingStart,
      endTime: bookingEnd,
      status: BookingStatus.active,
    );

    _bookings = [booking, ..._bookings];
    await _repository.saveLocations(_locations);
    await _repository.saveBookings(_bookings);
    notifyListeners();
    return booking;
  }

  Future<void> cancelBooking(String bookingId) async {
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return;

    final booking = _bookings[index];
    if (!booking.canCancel) return;

    _bookings = List.of(_bookings);
    _bookings[index] = booking.copyWith(status: BookingStatus.cancelled);

    final locIndex = _locations.indexWhere((l) => l.id == booking.locationId);
    if (locIndex != -1) {
      final location = _locations[locIndex];
      final slotIndex =
          location.slots.indexWhere((s) => s.id == booking.slotId);
      if (slotIndex != -1) {
        final updatedSlots = List.of(location.slots);
        updatedSlots[slotIndex] =
            updatedSlots[slotIndex].copyWith(status: SlotStatus.available);
        _locations = List.of(_locations);
        _locations[locIndex] = location.copyWith(slots: updatedSlots);
      }
    }

    await _repository.saveLocations(_locations);
    await _repository.saveBookings(_bookings);
    notifyListeners();
  }

  Future<void> addLocation({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required double hourlyRate,
    required int totalSlots,
    String category = 'Covered',
    String description = '',
  }) async {
    final prefix = name
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z]'), '')
        .padRight(2, 'P')
        .substring(0, 2);

    final newLocation = ParkingLocation(
      id: 'loc_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      address: address.trim(),
      latitude: latitude,
      longitude: longitude,
      hourlyRate: hourlyRate,
      category: category,
      description: description.trim(),
      slots: ParkingRepository.buildSlots(
        prefix: prefix,
        total: totalSlots,
        occupiedCount: 0,
      ),
    );

    _locations = [..._locations, newLocation];
    await _repository.saveLocations(_locations);
    notifyListeners();
  }

  Future<void> updateLocation({
    required String locationId,
    required String name,
    required String address,
    required double hourlyRate,
    required int totalSlots,
    double? latitude,
    double? longitude,
    String? category,
    String description = '',
  }) async {
    final index = _locations.indexWhere((l) => l.id == locationId);
    if (index == -1) return;

    final existing = _locations[index];
    final currentSlots = List.of(existing.slots);

    if (totalSlots > currentSlots.length) {
      final prefix = currentSlots.isNotEmpty
          ? currentSlots.first.label.split('-').first
          : 'PK';
      final extras = List.generate(
        totalSlots - currentSlots.length,
        (i) {
          final number = (currentSlots.length + i + 1)
              .toString()
              .padLeft(2, '0');
          return ParkingRepository.buildSlots(
            prefix: prefix,
            total: 1,
            occupiedCount: 0,
          ).first.copyWith(
                id: '${locationId}_$number',
                label: '$prefix-$number',
              );
        },
      );
      currentSlots.addAll(extras);
    } else if (totalSlots < currentSlots.length) {
      currentSlots.removeRange(totalSlots, currentSlots.length);
    }

    _locations = List.of(_locations);
    _locations[index] = existing.copyWith(
      name: name.trim(),
      address: address.trim(),
      latitude: latitude ?? existing.latitude,
      longitude: longitude ?? existing.longitude,
      hourlyRate: hourlyRate,
      category: category ?? existing.category,
      description: description.trim(),
      slots: currentSlots,
    );

    await _repository.saveLocations(_locations);
    notifyListeners();
  }

  Future<void> toggleSlotOccupancy(String locationId, String slotId) async {
    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) return;

    final location = _locations[locIndex];
    final slotIndex = location.slots.indexWhere((s) => s.id == slotId);
    if (slotIndex == -1) return;

    final updatedSlots = List.of(location.slots);
    final current = updatedSlots[slotIndex];
    final nextStatus = switch (current.status) {
      SlotStatus.available => SlotStatus.occupied,
      SlotStatus.occupied => SlotStatus.maintenance,
      SlotStatus.maintenance => SlotStatus.available,
    };
    updatedSlots[slotIndex] = current.copyWith(status: nextStatus);

    _locations = List.of(_locations);
    _locations[locIndex] = location.copyWith(slots: updatedSlots);
    await _repository.saveLocations(_locations);
    notifyListeners();
  }

  Future<String?> addSlot({
    required String locationId,
    required String label,
    required String vehicleType,
    SlotStatus status = SlotStatus.available,
  }) async {
    final cleanLabel = label.trim().toUpperCase();
    if (cleanLabel.isEmpty) {
      return 'Slot label is required.';
    }

    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) return 'Location not found.';

    final location = _locations[locIndex];
    if (location.slots.any((s) => s.label.toUpperCase() == cleanLabel)) {
      return 'Slot $cleanLabel already exists at this location.';
    }

    final newSlot = ParkingSlot(
      id: '${locationId}_slot_${DateTime.now().microsecondsSinceEpoch}',
      label: cleanLabel,
      vehicleType: vehicleType,
      status: status,
    );

    _locations = List.of(_locations);
    _locations[locIndex] = location.copyWith(
      slots: [...location.slots, newSlot],
    );
    await _repository.saveLocations(_locations);
    notifyListeners();
    return null;
  }

  Future<String?> updateSlot({
    required String locationId,
    required String slotId,
    required String label,
    required String vehicleType,
    required SlotStatus status,
  }) async {
    final cleanLabel = label.trim().toUpperCase();
    if (cleanLabel.isEmpty) {
      return 'Slot label is required.';
    }

    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) return 'Location not found.';

    final location = _locations[locIndex];
    final slotIndex = location.slots.indexWhere((s) => s.id == slotId);
    if (slotIndex == -1) return 'Slot not found.';

    final duplicate = location.slots.any(
      (s) => s.id != slotId && s.label.toUpperCase() == cleanLabel,
    );
    if (duplicate) {
      return 'Another slot already uses label $cleanLabel.';
    }

    final updatedSlots = List.of(location.slots);
    updatedSlots[slotIndex] = updatedSlots[slotIndex].copyWith(
      label: cleanLabel,
      vehicleType: vehicleType,
      status: status,
    );

    _locations = List.of(_locations);
    _locations[locIndex] = location.copyWith(slots: updatedSlots);
    await _repository.saveLocations(_locations);
    notifyListeners();
    return null;
  }

  Future<String?> removeSlot({
    required String locationId,
    required String slotId,
  }) async {
    final locIndex = _locations.indexWhere((l) => l.id == locationId);
    if (locIndex == -1) return 'Location not found.';

    final location = _locations[locIndex];
    if (location.slots.length <= 1) {
      return 'A location must have at least 1 parking slot.';
    }

    final updatedSlots =
        location.slots.where((s) => s.id != slotId).toList();
    _locations = List.of(_locations);
    _locations[locIndex] = location.copyWith(slots: updatedSlots);
    await _repository.saveLocations(_locations);
    notifyListeners();
    return null;
  }

  Future<void> deleteLocation(String locationId) async {
    _locations = _locations.where((l) => l.id != locationId).toList();
    await _repository.saveLocations(_locations);
    notifyListeners();
  }

  /// Exports all parking locations and bookings as a formatted JSON backup.
  String exportBackupJson() {
    return _repository.exportBackupJson(
      locations: _locations,
      bookings: _bookings,
    );
  }

  /// Validates and restores locations and bookings from a JSON backup string.
  ///
  /// Returns an error message on failure, or `null` when restore succeeds.
  Future<String?> restoreBackupJson(String rawJson) async {
    try {
      final data = _repository.parseBackupJson(rawJson);
      _locations = data.locations;
      _bookings = data.bookings;
      final savedLoc = await _repository.saveLocations(_locations);
      final savedBk = await _repository.saveBookings(_bookings);
      notifyListeners();
      if (!savedLoc || !savedBk) {
        return 'Backup loaded in memory, but failed to persist locally.';
      }
      return null;
    } on FormatException catch (error) {
      return error.message;
    } catch (error) {
      return 'Invalid backup data: $error';
    }
  }
}
