/// Lifecycle status of a parking slot booking.
enum BookingStatus { active, completed, cancelled }

/// Represents a slot reservation made by a user.
class Booking {
  const Booking({
    required this.id,
    required this.referenceCode,
    required this.userId,
    required this.userName,
    required this.vehicleNumber,
    required this.locationId,
    required this.locationName,
    required this.slotId,
    required this.slotLabel,
    required this.durationHours,
    required this.hourlyRate,
    required this.totalCost,
    required this.bookedAt,
    required this.startTime,
    required this.endTime,
    required this.status,
  });

  final String id;
  final String referenceCode;
  final String userId;
  final String userName;
  final String vehicleNumber;
  final String locationId;
  final String locationName;
  final String slotId;
  final String slotLabel;
  final int durationHours;
  final double hourlyRate;
  final double totalCost;
  final DateTime bookedAt;
  final DateTime startTime;
  final DateTime endTime;
  final BookingStatus status;

  bool get canCancel => status == BookingStatus.active;

  /// Returns true when this active booking overlaps `[otherStart, otherEnd)`.
  bool overlapsWith(DateTime otherStart, DateTime otherEnd) {
    if (status != BookingStatus.active) return false;
    return startTime.isBefore(otherEnd) && otherStart.isBefore(endTime);
  }

  Booking copyWith({BookingStatus? status}) {
    return Booking(
      id: id,
      referenceCode: referenceCode,
      userId: userId,
      userName: userName,
      vehicleNumber: vehicleNumber,
      locationId: locationId,
      locationName: locationName,
      slotId: slotId,
      slotLabel: slotLabel,
      durationHours: durationHours,
      hourlyRate: hourlyRate,
      totalCost: totalCost,
      bookedAt: bookedAt,
      startTime: startTime,
      endTime: endTime,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'referenceCode': referenceCode,
      'userId': userId,
      'userName': userName,
      'vehicleNumber': vehicleNumber,
      'locationId': locationId,
      'locationName': locationName,
      'slotId': slotId,
      'slotLabel': slotLabel,
      'durationHours': durationHours,
      'hourlyRate': hourlyRate,
      'totalCost': totalCost,
      'bookedAt': bookedAt.toIso8601String(),
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'status': status.name,
    };
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String?;
    final parsedStatus = BookingStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => BookingStatus.active,
    );
    final bookedAt = DateTime.parse(json['bookedAt'] as String);
    final durationHours = json['durationHours'] as int;
    final startTime = json['startTime'] != null
        ? DateTime.parse(json['startTime'] as String)
        : bookedAt;
    final endTime = json['endTime'] != null
        ? DateTime.parse(json['endTime'] as String)
        : startTime.add(Duration(hours: durationHours));

    return Booking(
      id: json['id'] as String,
      referenceCode:
          (json['referenceCode'] as String?) ?? (json['id'] as String),
      userId: json['userId'] as String,
      userName: json['userName'] as String,
      vehicleNumber: (json['vehicleNumber'] as String?) ?? 'Not specified',
      locationId: json['locationId'] as String,
      locationName: json['locationName'] as String,
      slotId: json['slotId'] as String,
      slotLabel: json['slotLabel'] as String,
      durationHours: durationHours,
      hourlyRate: (json['hourlyRate'] as num).toDouble(),
      totalCost: (json['totalCost'] as num).toDouble(),
      bookedAt: bookedAt,
      startTime: startTime,
      endTime: endTime,
      status: parsedStatus,
    );
  }
}
