import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/design_system.dart';
import '../config/map_style.dart';
import '../models/direct_ride.dart';
import '../services/direct_ride_service.dart';
import '../services/location_service.dart';
import '../services/websocket_service.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import '../widgets/ride_payment_card.dart';
import 'main_nav_screen.dart';

/// Passenger Point-to-Point (Direct) Ride tracking & completion screen.
class DirectRideScreen extends StatefulWidget {
  final DirectRide ride;

  const DirectRideScreen({super.key, required this.ride});

  @override
  State<DirectRideScreen> createState() => _DirectRideScreenState();
}

class _DirectRideScreenState extends State<DirectRideScreen> {
  late DirectRide _ride;
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final WebSocketService _wsService = WebSocketService();
  final LocationService _locationService = LocationService();
  StreamSubscription? _locationSub;
  StreamSubscription? _statusSub;
  Timer? _pollTimer;
  Timer? _riderLocationTimer;
  Timer? _wsReconnectTimer;
  gl.Position? _riderPosition;
  double? _driverLat;
  double? _driverLng;
  bool _hasFittedDriverBounds = false;
  bool _isCancelling = false;
  bool _driverArrived = false;
  int _rating = 0;
  bool _isRatingSubmitting = false;

  String? _etaLabel() {
    if (_driverLat == null || _driverLng == null) return null;
    final targetLat =
        _ride.status == 'STARTED' ? _ride.destinationLat : _ride.pickupLat;
    final targetLng =
        _ride.status == 'STARTED' ? _ride.destinationLng : _ride.pickupLng;
    if (targetLat == 0.0 && targetLng == 0.0) return null;
    final meters = gl.Geolocator.distanceBetween(
      _driverLat!,
      _driverLng!,
      targetLat,
      targetLng,
    );
    final km = meters / 1000.0;
    final mins = max(1, (km / 22.0 * 60).round());
    final distText =
        km < 1.0 ? '${meters.round()} m' : '${km.toStringAsFixed(1)} km';
    return _ride.status == 'STARTED'
        ? '~$mins min to drop · $distText'
        : '~$mins min away · $distText';
  }

  Future<void> _submitRatingAndExit() async {
    setState(() => _isRatingSubmitting = true);
    try {
      if (_rating > 0) {
        await DirectRideService.rateDriver(_ride.id, _rating);
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) setState(() => _isRatingSubmitting = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _ride = widget.ride;
    _rebuildMarkers();
    if (_ride.isActive) {
      _initRiderLocationTracking();
      _connectWebSocket();
      // Fallback REST poll in case WebSocket temporarily drops
      _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) => _poll());
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _riderLocationTimer?.cancel();
    _wsReconnectTimer?.cancel();
    _locationSub?.cancel();
    _statusSub?.cancel();
    _locationService.dispose();
    _wsService.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _initRiderLocationTracking() async {
    final pos = await _locationService.getCurrentPosition();
    if (pos != null && mounted) {
      _riderPosition = pos;
      _sendRiderLocation(pos);
    }

    _locationService.startTracking(
      distanceFilter: 10,
      onPosition: (p) {
        if (!mounted) return;
        _riderPosition = p;
        _sendRiderLocation(p);
      },
    );

    _riderLocationTimer?.cancel();
    _riderLocationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_riderPosition != null &&
          _ride.isActive &&
          _ride.status != 'STARTED') {
        _sendRiderLocation(_riderPosition!);
      }
    });
  }

  void _sendRiderLocation(gl.Position pos) {
    if (_wsService.isConnected && _ride.isActive && _ride.status != 'STARTED') {
      _wsService.sendDirectRidePassengerLocation(
        rideId: _ride.id,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
    }
  }

  void _connectWebSocket() {
    _wsService.connect(
      onConnected: () {
        _wsReconnectTimer?.cancel();
        _wsService.subscribeToDirectRide(_ride.id);
        if (_riderPosition != null &&
            _ride.isActive &&
            _ride.status != 'STARTED') {
          _sendRiderLocation(_riderPosition!);
        }
      },
      onDisconnected: () {
        if (!_ride.isActive) return;
        _wsReconnectTimer?.cancel();
        _wsReconnectTimer = Timer(const Duration(seconds: 4), () {
          if (mounted && _ride.isActive) _connectWebSocket();
        });
      },
    );

    _locationSub?.cancel();
    _locationSub = _wsService.locationUpdates.listen((update) {
      if (!mounted) return;
      if (update.latitude == 0.0 && update.longitude == 0.0) return;
      setState(() {
        _driverLat = update.latitude;
        _driverLng = update.longitude;
        _rebuildMarkers();
      });
      _fitDriverOnFirstUpdate(update.latitude, update.longitude);
    });

    _statusSub?.cancel();
    _statusSub = _wsService.directRideUpdates.listen((event) {
      if (!mounted) return;
      if (event.type == 'ARRIVED') {
        setState(() => _driverArrived = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your driver has arrived at pickup!'),
            backgroundColor: IniatoColors.primaryGreen,
          ),
        );
        return;
      }
      try {
        final latest = DirectRide.fromJson(event.data);
        setState(() {
          _ride = latest;
          if (latest.status == 'STARTED') _driverArrived = false;
        });
      } catch (_) {
        _poll();
      }
      if (!_ride.isActive) {
        _pollTimer?.cancel();
        _riderLocationTimer?.cancel();
        _locationService.stopTracking();
      }
    });
  }

  void _fitDriverOnFirstUpdate(double lat, double lng) {
    if (_hasFittedDriverBounds || _mapController == null) return;
    _hasFittedDriverBounds = true;
    final allLats = [lat, _ride.pickupLat, _ride.destinationLat]
        .where((v) => v != 0.0)
        .toList();
    final allLngs = [lng, _ride.pickupLng, _ride.destinationLng]
        .where((v) => v != 0.0)
        .toList();
    if (allLats.length >= 2 && allLngs.length >= 2) {
      final minLat = allLats.reduce(min);
      final maxLat = allLats.reduce(max);
      final minLng = allLngs.reduce(min);
      final maxLng = allLngs.reduce(max);
      if (minLat != maxLat || minLng != maxLng) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(minLat, minLng),
              northeast: LatLng(maxLat, maxLng),
            ),
            65,
          ),
        );
        return;
      }
    }
    _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15.0),
    );
  }

  Future<void> _poll() async {
    // Skip fallback REST polling while WebSocket is live.
    if (_wsService.isConnected) return;
    final latest = await DirectRideService.getRide(_ride.id);
    if (latest != null && mounted) {
      setState(() => _ride = latest);
      if (!_ride.isActive) {
        _pollTimer?.cancel();
        _riderLocationTimer?.cancel();
        _locationService.stopTracking();
      }
    }
  }

  void _rebuildMarkers() {
    final next = <Marker>{};
    if (_ride.pickupLat != 0 && _ride.pickupLng != 0) {
      next.add(Marker(
        markerId: const MarkerId('pickup'),
        position: LatLng(_ride.pickupLat, _ride.pickupLng),
        infoWindow: InfoWindow(title: _ride.pickupLocationName),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ));
    }
    if (_ride.destinationLat != 0 && _ride.destinationLng != 0) {
      next.add(Marker(
        markerId: const MarkerId('destination'),
        position: LatLng(_ride.destinationLat, _ride.destinationLng),
        infoWindow: InfoWindow(title: _ride.destinationName),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ));
    }
    if (_driverLat != null && _driverLng != null) {
      next.add(Marker(
        markerId: const MarkerId('driver'),
        position: LatLng(_driverLat!, _driverLng!),
        infoWindow: InfoWindow(title: _ride.driverName ?? 'Driver (live)'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ));
    }
    _markers
      ..clear()
      ..addAll(next);
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _drawRoutePolyline();
  }

  Future<void> _drawRoutePolyline() async {
    List<LatLng> points = [];
    try {
      final url = Uri.parse(
        '${ApiConfig.googleDirectionsBase}'
        '?origin=${_ride.pickupLat},${_ride.pickupLng}'
        '&destination=${_ride.destinationLat},${_ride.destinationLng}'
        '&mode=driving&key=${ApiConfig.googleMapsApiKey}',
      );
      final resp = await http.get(url);
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final routes = json['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final encoded =
              routes[0]['overview_polyline']?['points'] as String? ?? '';
          if (encoded.isNotEmpty) {
            points = decodeGooglePolyline(encoded);
          }
        }
      }
    } catch (_) {}

    if (points.isEmpty) {
      points = [
        LatLng(_ride.pickupLat, _ride.pickupLng),
        LatLng(_ride.destinationLat, _ride.destinationLng),
      ];
    }

    if (!mounted) return;
    setState(() {
      _polylines
        ..clear()
        ..add(Polyline(
          polylineId: const PolylineId('direct_route'),
          points: points,
          color: IniatoColors.primaryGreen,
          width: 5,
        ));
    });

    if (_mapController != null && points.isNotEmpty) {
      final lats = points.map((p) => p.latitude).toList();
      final lngs = points.map((p) => p.longitude).toList();
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(lats.reduce(min), lngs.reduce(min)),
            northeast: LatLng(lats.reduce(max), lngs.reduce(max)),
          ),
          70,
        ),
      );
    }
  }

  Future<void> _cancelRide() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel ride?'),
        content: const Text(
          'Are you sure you want to cancel this point-to-point ride?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep ride'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Cancel ride',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _isCancelling = true);
    final ok = await DirectRideService.cancelDirectRide(_ride.id);
    if (!mounted) return;
    setState(() => _isCancelling = false);
    if (ok) {
      _pollTimer?.cancel();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Point-to-point ride cancelled')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not cancel ride')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRequested = _ride.status == 'REQUESTED';
    final isAccepted = _ride.status == 'ACCEPTED';
    final isStarted = _ride.status == 'STARTED';
    final isCompleted = _ride.status == 'COMPLETED';
    final isCancelled = _ride.status == 'CANCELLED';

    if (isCompleted) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: IniatoColors.softMint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: IniatoColors.success,
                    size: 52,
                  ),
                ),
                const SizedBox(height: 16),
                const AutoRickshawIllustration(size: 74),
                const SizedBox(height: 16),
                const Text(
                  "You've arrived!",
                  style: IniatoTypography.displayHeading,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Point-to-point ride completed',
                  style: IniatoTypography.secondary,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: IniatoColors.lightMint,
                    borderRadius: BorderRadius.circular(IniatoRadius.card),
                  ),
                  child: Row(
                    children: [
                      const IniatoRouteIndicator(lineHeight: 24, nodeSize: 13),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _ride.pickupLocationName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: IniatoTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _ride.destinationName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: IniatoTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_ride.estimatedFare != null) ...[
                  const SizedBox(height: 16),
                  RidePaymentCard(
                    amount: _ride.estimatedFare!,
                    convenienceFee: _ride.convenienceFee,
                    driverName: _ride.driverName,
                    driverUpiId: _ride.driverUpiId,
                    note: 'Iniato Direct Ride #${_ride.id}',
                  ),
                ],
                const SizedBox(height: 16),
                // Driver rating card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(IniatoRadius.card),
                    border: Border.all(color: IniatoColors.border),
                    boxShadow: IniatoShadows.card,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Rate your driver',
                        style: IniatoTypography.sectionHeading,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (i) {
                          final filled = i < _rating;
                          return GestureDetector(
                            onTap: () => setState(() => _rating = i + 1),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Icon(
                                filled
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 36,
                                color: filled
                                    ? IniatoColors.brandOrange
                                    : IniatoColors.border,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                IniatoButton(
                  label: 'Return home',
                  height: 56,
                  isLoading: _isRatingSubmitting,
                  onPressed: _submitRatingAndExit,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: IniatoColors.background,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.sizeOf(context).height * 0.54,
            child: kIsWeb
                ? const IniatoOrganicMapFallback(
                    showUserMarker: false,
                    showRouteLine: true,
                    autoCount: 1,
                  )
                : GoogleMap(
                    style: iniatoGoogleMapStyle,
                    initialCameraPosition: CameraPosition(
                      target: LatLng(_ride.pickupLat, _ride.pickupLng),
                      zoom: 14.0,
                    ),
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    markers: _markers,
                    polylines: _polylines,
                    onMapCreated: _onMapCreated,
                  ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            child: const IniatoLogo(height: 42, floatingCard: true),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isStarted || isAccepted
                    ? IniatoColors.primaryGreen
                    : isCancelled
                        ? IniatoColors.softError
                        : IniatoColors.softOrange,
                borderRadius: BorderRadius.circular(IniatoRadius.pill),
                boxShadow: IniatoShadows.floating,
              ),
              child: Text(
                _ride.statusLabel,
                style: IniatoTypography.caption.copyWith(
                  color: isStarted || isAccepted
                      ? Colors.white
                      : isCancelled
                          ? IniatoColors.error
                          : const Color(0xFFB4690E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: IniatoBottomSheet(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.paddingOf(context).bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isRequested
                              ? 'Finding a private auto...'
                              : isAccepted
                                  ? 'Driver on the way'
                                  : isStarted
                                      ? 'Point-to-point ride in progress'
                                      : 'Ride cancelled',
                          style: IniatoTypography.screenHeading,
                        ),
                      ),
                      if (isRequested) const IniatoLoadingIndicator(),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: IniatoColors.lightMint,
                      borderRadius: BorderRadius.circular(IniatoRadius.button),
                    ),
                    child: Row(
                      children: [
                        const IniatoRouteIndicator(
                            lineHeight: 22, nodeSize: 12),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _ride.pickupLocationName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IniatoTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _ride.destinationName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IniatoTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_driverArrived && isAccepted) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: IniatoColors.softMint,
                        borderRadius: BorderRadius.circular(IniatoRadius.sm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: IniatoColors.primaryGreen, size: 17),
                          const SizedBox(width: 8),
                          Text(
                            'Driver has arrived at pickup!',
                            style: IniatoTypography.caption.copyWith(
                              color: IniatoColors.primaryGreen,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_etaLabel() != null &&
                      (isAccepted || isStarted)) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: IniatoColors.lightMint,
                        borderRadius: BorderRadius.circular(IniatoRadius.sm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.schedule_rounded,
                              color: IniatoColors.primaryGreen, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            _etaLabel()!,
                            style: IniatoTypography.caption.copyWith(
                              color: IniatoColors.primaryGreen,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_ride.driverName != null &&
                      _ride.driverName!.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    IniatoDriverCard(
                      driverName: _ride.driverName!,
                      vehicleNumber: _ride.vehicleNumber,
                    ),
                  ],
                  if (_ride.estimatedFare != null) ...[
                    const SizedBox(height: 12),
                    IniatoFareCard(
                      label: 'Point-to-point fare',
                      amountText: '₹${_ride.estimatedFare!.toStringAsFixed(0)}',
                    ),
                  ],
                  if (_ride.isCancellable) ...[
                    const SizedBox(height: 16),
                    IniatoButton(
                      label: 'Cancel ride',
                      outlined: true,
                      color: IniatoColors.error,
                      isLoading: _isCancelling,
                      onPressed: _cancelRide,
                    ),
                  ] else if (isCancelled) ...[
                    const SizedBox(height: 16),
                    IniatoButton(
                      label: 'Back to home',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
