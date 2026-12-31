/// Maps to DirectRideResponseDTO from the backend.
class DirectRide {
  final int id;
  final int? driverId;
  final int? passengerId;
  final double pickupLat;
  final double pickupLng;
  final double destinationLat;
  final double destinationLng;
  final String pickupLocationName;
  final String destinationName;
  final DateTime? requestedTime;
  final DateTime? acceptedTime;
  final DateTime? startTime;
  final DateTime? endTime;
  final String status;
  final double? estimatedFare;
  final String? vehicleType;
  final String? vehicleNumber;
  final int passengerCount;
  final String? passengerName;
  final String? driverName;
  final String? driverUpiId;
  final double? driverRating;
  final double? convenienceFee;

  const DirectRide({
    required this.id,
    this.driverId,
    this.passengerId,
    required this.pickupLat,
    required this.pickupLng,
    required this.destinationLat,
    required this.destinationLng,
    required this.pickupLocationName,
    required this.destinationName,
    this.requestedTime,
    this.acceptedTime,
    this.startTime,
    this.endTime,
    required this.status,
    this.estimatedFare,
    this.vehicleType,
    this.vehicleNumber,
    this.passengerCount = 1,
    this.passengerName,
    this.driverName,
    this.driverUpiId,
    this.driverRating,
    this.convenienceFee,
  });

  factory DirectRide.fromJson(Map<String, dynamic> json) {
    return DirectRide(
      id: (json['id'] as num?)?.toInt() ?? 0,
      driverId: (json['driverId'] as num?)?.toInt(),
      passengerId: (json['passengerId'] as num?)?.toInt(),
      pickupLat: (json['pickupLat'] as num?)?.toDouble() ?? 0.0,
      pickupLng: (json['pickupLng'] as num?)?.toDouble() ?? 0.0,
      destinationLat: (json['destinationLat'] as num?)?.toDouble() ?? 0.0,
      destinationLng: (json['destinationLng'] as num?)?.toDouble() ?? 0.0,
      pickupLocationName:
          json['pickupLocationName']?.toString() ?? 'Pickup location',
      destinationName: json['destinationName']?.toString() ?? 'Destination',
      requestedTime: _parseDate(json['requestedTime']),
      acceptedTime: _parseDate(json['acceptedTime']),
      startTime: _parseDate(json['startTime']),
      endTime: _parseDate(json['endTime']),
      status: json['status']?.toString() ?? 'REQUESTED',
      estimatedFare: (json['estimatedFare'] as num?)?.toDouble(),
      vehicleType: json['vehicleType']?.toString(),
      vehicleNumber: json['vehicleNumber']?.toString(),
      passengerCount: (json['passengerCount'] as num?)?.toInt() ?? 1,
      passengerName: json['passengerName']?.toString(),
      driverName: json['driverName']?.toString(),
      driverUpiId: json['driverUpiId']?.toString(),
      driverRating: (json['driverRating'] as num?)?.toDouble(),
      convenienceFee: (json['convenienceFee'] as num?)?.toDouble(),
    );
  }

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is DateTime) return val.toLocal();
    if (val is List && val.length >= 3) {
      final y = (val[0] as num).toInt();
      final m = (val[1] as num).toInt();
      final d = (val[2] as num).toInt();
      final h = val.length > 3 ? (val[3] as num).toInt() : 0;
      final min = val.length > 4 ? (val[4] as num).toInt() : 0;
      final s = val.length > 5 ? (val[5] as num).toInt() : 0;
      return DateTime(y, m, d, h, min, s).toLocal();
    }
    final dt = DateTime.tryParse(val.toString());
    return dt == null ? null : (dt.isUtc ? dt.toLocal() : dt);
  }

  bool get isActive =>
      status == 'REQUESTED' || status == 'ACCEPTED' || status == 'STARTED';

  bool get isCancellable => status == 'REQUESTED' || status == 'ACCEPTED';

  String get statusLabel {
    switch (status) {
      case 'REQUESTED':
        return 'Finding driver';
      case 'ACCEPTED':
        return 'Driver on the way';
      case 'STARTED':
        return 'In progress';
      case 'COMPLETED':
        return 'Completed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }
}

/// Maps to FareEstimateResponseDTO for point-to-point rides.
class DirectFareEstimate {
  final double distanceKm;
  final double totalFare;
  final double perPassengerFare;
  final double convenienceFee;
  final double netFare;

  const DirectFareEstimate({
    required this.distanceKm,
    required this.totalFare,
    required this.perPassengerFare,
    this.convenienceFee = 0,
    this.netFare = 0,
  });

  factory DirectFareEstimate.fromJson(Map<String, dynamic> json) {
    return DirectFareEstimate(
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      totalFare: (json['totalFare'] as num?)?.toDouble() ?? 0.0,
      perPassengerFare: (json['perPassengerFare'] as num?)?.toDouble() ?? 0.0,
      convenienceFee: (json['convenienceFee'] as num?)?.toDouble() ?? 0.0,
      netFare: (json['netFare'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
