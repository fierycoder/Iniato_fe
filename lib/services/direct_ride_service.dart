import 'dart:convert';
import '../config/api_config.dart';
import '../models/direct_ride.dart';
import 'api_service.dart';

/// Passenger-side API service for Point-to-Point (Direct) rides.
class DirectRideService {
  static Future<DirectFareEstimate?> estimateDetailed({
    required double pickupLat,
    required double pickupLng,
    required double destLat,
    required double destLng,
    required String pickupName,
    required String destName,
  }) async {
    try {
      final resp = await ApiService.post(
        ApiConfig.directRideEstimateDetailed,
        body: {
          'pickupLat': pickupLat,
          'pickupLng': pickupLng,
          'destLat': destLat,
          'destLng': destLng,
          'pickupLocationName': pickupName,
          'destinationName': destName,
          'vehicleType': 'AUTO',
          'passengerCount': 1,
        },
      );
      if (resp.statusCode == 200) {
        return DirectFareEstimate.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<DirectRide?> requestDirectRide({
    required double pickupLat,
    required double pickupLng,
    required double destLat,
    required double destLng,
    required String pickupName,
    required String destName,
    int passengerCount = 1,
  }) async {
    final resp = await ApiService.post(
      ApiConfig.directRideRequest,
      body: {
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'destLat': destLat,
        'destLng': destLng,
        'pickupLocationName': pickupName,
        'destinationName': destName,
        'vehicleType': 'AUTO',
        'passengerCount': passengerCount,
      },
    );
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      return DirectRide.fromJson(
        jsonDecode(resp.body) as Map<String, dynamic>,
      );
    }
    return null;
  }

  static Future<DirectRide?> getRide(int rideId) async {
    try {
      final resp = await ApiService.get(ApiConfig.directRideById(rideId));
      if (resp.statusCode == 200) {
        return DirectRide.fromJson(
          jsonDecode(resp.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<List<DirectRide>> getMyDirectRides() async {
    try {
      final resp = await ApiService.get(ApiConfig.directRideMyRides);
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        return list
            .map((e) => DirectRide.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<bool> cancelDirectRide(int rideId) async {
    try {
      final resp = await ApiService.post(ApiConfig.directRideCancel(rideId));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> rateDriver(int rideId, int rating) async {
    try {
      final resp = await ApiService.post(
        '/api/direct-rides/$rideId/rate',
        body: {'rating': rating},
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
