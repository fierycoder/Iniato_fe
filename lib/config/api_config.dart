/// Centralized API configuration for the Iniato app.
/// Change rl] to match your backend server address.
class ApiConfig {
  // ─── Change this to match your run target ───
  // Android Emulator : 'http://10.0.2.2:8081'
  // Physical device  : 'http://192.168.1.30:8081'   ← your machine's LAN IP
  // Windows desktop  : 'http://localhost:8081'
  static const String baseUrl = 'https://iniato.duckdns.org';

  // WebSocket
  static const String wsUrl = 'https://iniato.duckdns.org/ws/driver-location';

  // Google Maps — pass via --dart-define=GOOGLE_MAPS_API_KEY=your_key
  static const String googleMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const String googleGeocodingBase =
      'https://maps.googleapis.com/maps/api/geocode/json';
  static const String googlePlacesAutocompleteBase =
      'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const String googlePlaceDetailsBase =
      'https://maps.googleapis.com/maps/api/place/details/json';
  static const String googleDirectionsBase =
      'https://maps.googleapis.com/maps/api/directions/json';

  // ─── Auth ───
  static const String registerRider = '/api/auth/register/rider'; // + /{phone}
  static const String registerSendOtp = '/api/auth/register/rider/send-otp';
  static const String registerVerifyOtp = '/api/auth/register/rider/verify-otp';
  static const String loginSendOtp = '/api/auth/login/send-otp';
  static const String loginVerifyOtp = '/api/auth/login/verify-otp';
  static const String login = '/api/auth/login';
  static const String logout = '/api/auth/logout';
  static const String refreshToken = '/api/auth/refresh';

  // ─── Passenger Profile ───
  static const String passengerProfile = '/api/passenger/profile';

  // ─── Rides ───
  static const String rideRequest = '/api/rides/request';
  static const String myRides = '/api/rides/my';
  static String leaveRide(int rideId) => '/api/rides/$rideId/leave';
  static String cancelRide(int rideId) => '/api/rides/$rideId/cancel';
  static String requestDropOff(int rideId) =>
      '/api/rides/$rideId/request-dropoff';
  static String rateDriver(int rideId) => '/api/rides/$rideId/rate';

  // ─── Matching ───
  static const String matchingFind = '/api/matching/find';
  static const String matchingRequest = '/api/matching/request';

  // ─── Routes ───
  static const String nearbyRoutes = '/api/routes/nearby';

  // ─── Fare ───
  static const String fareEstimate = '/api/fare/estimate';

  // ─── Payments ───
  static const String paymentSplit = '/api/payments/split';

  // ─── Direct Rides (Point-to-Point) ───
  static const String directRideRequest = '/api/direct-rides/request';
  static const String directRideEstimateDetailed =
      '/api/direct-rides/estimate/detailed';
  static const String directRideMyRides = '/api/direct-rides/my-rides';
  static String directRideById(int rideId) => '/api/direct-rides/$rideId';
  static String directRideCancel(int rideId) =>
      '/api/direct-rides/$rideId/cancel';
}
