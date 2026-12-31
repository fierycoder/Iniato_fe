/// Maps to RideResponseDTO from the backend.
class Ride {
  final int rideId;
  final String? passengerPhone;
  final String? driverPhone;
  final String? driverName;
  final String? driverUpiId;
  final String? vehicleNumber;
  final double? driverRating;
  final String pickupLocation; // full route origin (A→C)
  final String destination; // full route destination (A→C)
  /// Rider's own boarding point — populated when the backend returns a
  /// passenger-specific field (passengerPickup / boardingLocation).
  /// Falls back to [pickupLocation] when absent.
  final String passengerPickup;

  /// Rider's own alighting point — populated from passengerDestination /
  /// alightingLocation. Falls back to [destination] when absent.
  final String passengerDest;
  final DateTime? requestedTime;
  final String status;
  final String? passengerStatus;
  final double? fareShare;
  final List<String> passengers;

  Ride({
    required this.rideId,
    this.passengerPhone,
    this.driverPhone,
    this.driverName,
    this.driverUpiId,
    this.vehicleNumber,
    this.driverRating,
    required this.pickupLocation,
    required this.destination,
    String? passengerPickup,
    String? passengerDest,
    this.requestedTime,
    required this.status,
    this.passengerStatus,
    this.fareShare,
    this.passengers = const [],
  })  : passengerPickup = passengerPickup?.isNotEmpty == true
            ? passengerPickup!
            : pickupLocation,
        passengerDest =
            passengerDest?.isNotEmpty == true ? passengerDest! : destination;

  factory Ride.fromJson(Map<String, dynamic> json) {
    return Ride(
      rideId: (json['rideId'] as num?)?.toInt() ?? 0,
      passengerPhone:
          (json['passengerPhone'] ?? json['passengerEmail'])?.toString(),
      driverPhone: (json['driverPhone'] ?? json['driverEmail'])?.toString(),
      driverName: json['driverName']?.toString(),
      driverUpiId: json['driverUpiId']?.toString(),
      vehicleNumber: json['vehicleNumber']?.toString(),
      driverRating: (json['driverRating'] as num?)?.toDouble(),
      pickupLocation: json['pickupLocation']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      // Try several naming conventions for the rider's own boarding/alighting.
      passengerPickup: (json['passengerPickup'] ??
              json['passengerPickupLocation'] ??
              json['boardingLocation'] ??
              json['riderPickup'] ??
              '')
          ?.toString(),
      passengerDest: (json['passengerDestination'] ??
              json['passengerDest'] ??
              json['alightingLocation'] ??
              json['riderDestination'] ??
              '')
          ?.toString(),
      requestedTime: _parseDateTime(json['requestedTime']),
      status: json['status']?.toString() ?? 'POOL_FORMING',
      passengerStatus: json['passengerStatus']?.toString(),
      fareShare: (json['fareShare'] as num?)?.toDouble(),
      passengers: (json['passengers'] as List<dynamic>?)
              ?.where((p) => p != null)
              .map((p) => p.toString())
              .toList() ??
          [],
    );
  }

  static DateTime? _parseDateTime(dynamic val) {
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
    final str = val.toString().trim();
    if (str.isEmpty) return null;
    final dt = DateTime.tryParse(str);
    if (dt == null) return null;
    return dt.isUtc ? dt.toLocal() : dt;
  }

  /// Human-readable ride status label.
  String get statusLabel {
    switch (status) {
      case 'POOL_FORMING':
        return 'Waiting for driver';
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

  /// Human-readable label for the passenger's own status on this ride.
  String get passengerStatusLabel {
    switch (passengerStatus) {
      case 'PENDING':
        return 'Awaiting acceptance';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'DROPPED':
        return 'Dropped off';
      case 'COMPLETED':
        return 'Completed';
      case 'LEFT':
        return 'Left';
      default:
        return passengerStatus ?? statusLabel;
    }
  }

  bool get isActive =>
      (status == 'POOL_FORMING' || status == 'STARTED') &&
      passengerStatus != 'DROPPED' &&
      passengerStatus != 'DROPPED_OFF' &&
      passengerStatus != 'LEFT' &&
      passengerStatus != 'COMPLETED';

  bool get isCancellable =>
      status != 'COMPLETED' &&
      status != 'CANCELLED' &&
      passengerStatus != 'LEFT' &&
      passengerStatus != 'DROPPED' &&
      passengerStatus != 'COMPLETED';
}

/// Ride request DTO sent to the backend.
class RideRequestDTO {
  final int? rideId;
  final double pickupLat;
  final double pickupLng;
  final double destLat;
  final double destLng;
  final String? pickupTime;
  final String pickupLocation;
  final String destination;

  RideRequestDTO({
    this.rideId,
    required this.pickupLat,
    required this.pickupLng,
    required this.destLat,
    required this.destLng,
    this.pickupTime,
    required this.pickupLocation,
    required this.destination,
  });

  Map<String, dynamic> toJson() {
    return {
      if (rideId != null) 'rideId': rideId,
      'pickupLat': pickupLat,
      'pickupLng': pickupLng,
      'destLat': destLat,
      'destLng': destLng,
      'pickupTime': pickupTime ?? DateTime.now().toIso8601String(),
      'pickupLocation': pickupLocation,
      'destination': destination,
    };
  }
}
