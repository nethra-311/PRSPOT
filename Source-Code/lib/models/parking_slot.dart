/// Supported availability states for an individual parking slot.
enum SlotStatus { available, occupied, maintenance }

/// Represents an individual parking slot within a parking location.
///
/// Using [SlotStatus] guarantees total slots equal the exact sum of
/// available, occupied, and maintenance slots with no contradictory flags.
class ParkingSlot {
  const ParkingSlot({
    required this.id,
    required this.label,
    SlotStatus? status,
    bool isOccupied = false,
    this.vehicleType = 'Car',
  }) : status = status ??
            (isOccupied ? SlotStatus.occupied : SlotStatus.available);

  final String id;
  final String label;
  final SlotStatus status;
  final String vehicleType;

  /// True only when the slot is open for booking.
  bool get isAvailable => status == SlotStatus.available;

  /// True when the slot is unavailable (occupied or under maintenance).
  bool get isOccupied => status != SlotStatus.available;

  ParkingSlot copyWith({
    String? id,
    String? label,
    SlotStatus? status,
    bool? isOccupied,
    String? vehicleType,
  }) {
    final resolvedStatus = status ??
        (isOccupied != null
            ? (isOccupied ? SlotStatus.occupied : SlotStatus.available)
            : this.status);

    return ParkingSlot(
      id: id ?? this.id,
      label: label ?? this.label,
      status: resolvedStatus,
      vehicleType: vehicleType ?? this.vehicleType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'status': status.name,
      'isOccupied': isOccupied,
      'vehicleType': vehicleType,
    };
  }

  factory ParkingSlot.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    SlotStatus parsedStatus;
    if (rawStatus != null) {
      parsedStatus = SlotStatus.values.firstWhere(
        (s) => s.name == rawStatus,
        orElse: () => SlotStatus.available,
      );
    } else {
      parsedStatus = (json['isOccupied'] as bool? ?? false)
          ? SlotStatus.occupied
          : SlotStatus.available;
    }

    return ParkingSlot(
      id: json['id'] as String,
      label: json['label'] as String,
      status: parsedStatus,
      vehicleType: (json['vehicleType'] as String?) ?? 'Car',
    );
  }
}
