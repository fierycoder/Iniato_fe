/// Maps to FareEstimateResponseDTO.
class FareEstimate {
  final double distanceKm;
  final double totalFare;
  final double perPassengerFare;
  final double convenienceFee;

  FareEstimate({
    required this.distanceKm,
    required this.totalFare,
    required this.perPassengerFare,
    this.convenienceFee = 0.0,
  });

  factory FareEstimate.fromJson(Map<String, dynamic> json) {
    return FareEstimate(
      distanceKm: (json['distanceKm'] as num? ?? 0).toDouble(),
      totalFare: (json['totalFare'] as num? ?? 0).toDouble(),
      perPassengerFare: (json['perPassengerFare'] as num? ?? 0).toDouble(),
      convenienceFee: (json['convenienceFee'] as num? ?? 0).toDouble(),
    );
  }
}
