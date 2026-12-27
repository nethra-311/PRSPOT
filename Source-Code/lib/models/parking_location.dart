import 'parking_slot.dart';

/// Represents a parking facility shown on the map and dashboard.
class ParkingLocation {
  const ParkingLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.hourlyRate,
    required this.slots,
    this.category = 'Covered',
    this.description = '',
  });

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double hourlyRate;
  final List<ParkingSlot> slots;
  final String category;
  final String description;

  int get totalSlots => slots.length;

  int get availableSlots =>
      slots.where((slot) => slot.status == SlotStatus.available).length;

  int get occupiedSlots =>
      slots.where((slot) => slot.status == SlotStatus.occupied).length;

  int get maintenanceSlots =>
      slots.where((slot) => slot.status == SlotStatus.maintenance).length;

  double get occupancyRatio => totalSlots == 0
      ? 0.0
      : (occupiedSlots + maintenanceSlots) / totalSlots;

  String get availabilityStatus {
    if (availableSlots == 0) return 'Full';
    if (availableSlots <= (totalSlots * 0.25).ceil()) return 'Limited';
    return 'Available';
  }

  ParkingLocation copyWith({
    String? id,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? hourlyRate,
    List<ParkingSlot>? slots,
    String? category,
    String? description,
  }) {
    return ParkingLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      slots: slots ?? this.slots,
      category: category ?? this.category,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'hourlyRate': hourlyRate,
      'slots': slots.map((s) => s.toJson()).toList(),
      'category': category,
      'description': description,
    };
  }

  factory ParkingLocation.fromJson(Map<String, dynamic> json) {
    final rawSlots = (json['slots'] as List<dynamic>? ?? []);
    return ParkingLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      hourlyRate: (json['hourlyRate'] as num).toDouble(),
      slots: rawSlots
          .map((item) => ParkingSlot.fromJson(item as Map<String, dynamic>))
          .toList(),
      category: (json['category'] as String?) ?? 'Covered',
      description: (json['description'] as String?) ?? '',
    );
  }
}
