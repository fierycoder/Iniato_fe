import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';
import '../config/design_system.dart';
import '../config/map_style.dart';
import '../config/theme.dart';
import '../models/ride.dart';
import '../models/fare_estimate.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/websocket_service.dart';
import '../services/ride_service.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import 'ride_complete_screen.dart';
import 'main_nav_screen.dart';

/// Real-time ride tracking with WebSocket driver location updates.
class ActiveRideScreen extends StatefulWidget {
  final Ride ride;
  final String pickupName;
  final String destName;
  final double pickupLat;
  final double pickupLng;
  final double destLat;
  final double destLng;

  const ActiveRideScreen({
    super.key,
    required this.ride,
    required this.pickupName,
    required this.destName,
    this.pickupLat = 0.0,
    this.pickupLng = 0.0,
    this.destLat = 0.0,
    this.destLng = 0.0,
  });

  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen> {
  final WebSocketService _wsService = WebSocketService();
  final LocationService _riderLocationService = LocationService();
  GoogleMapController? _mapController;
  StreamSubscription? _locationSub;
  StreamSubscription? _statusSub;
  Timer? _wsReconnectTimer;
  Timer? _riderLocationTimer;
  gl.Position? _riderPosition;
  bool _hasFittedDriverBounds = false;

  String _rideStatus = 'PENDING_ACCEPTANCE';
  double? _driverLat, _driverLng;
  double? _currentFare;
  int _activeRiderCount = 1;
  bool _isCancelling = false;
  bool _isRequestingDropOff = false;
  bool _dropOffRequested = false;
  bool _alreadyDropped = false;
  bool _driverArrived = false;
  String? _myPhone;

  String? _etaLabel() {
    if (_driverLat == null || _driverLng == null) return null;
    final targetLat = _rideStatus == 'STARTED' ? widget.destLat : widget.pickupLat;
    final targetLng = _rideStatus == 'STARTED' ? widget.destLng : widget.pickupLng;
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
    return _rideStatus == 'STARTED'
        ? '~$mins min to drop · $distText'
        : '~$mins min away · $distText';
  }

  Future<void> _callDriver() async {
    final phone = widget.ride.driverPhone;
    if (phone == null || phone.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Driver contact unavailable')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Call driver: $phone')),
      );
    }
  }

  Future<void> _triggerSos() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Emergency SOS'),
        content: const Text('Call emergency services (112) immediately?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: IniatoColors.error),
            child: const Text('Call 112', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final uri = Uri(scheme: 'tel', path: '112');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dial 112 for emergency help')),
      );
    }
  }

  // Map state
  bool _routeDrawn = false;
  final Set<Polyline> _polylines = {};
  final Set<Marker> _markers = {};

  // Queued PASSENGER_DROPPED events that arrived before phone loaded
  String? _pendingDroppedPhone;
  double? _pendingDroppedFare;
  double? _pendingDroppedDist;
  double? _pendingDroppedFee;
  String? _pendingDroppedDriverName;
  String? _pendingDroppedDriverUpi;

  // Queued RIDE_COMPLETED event that arrived before phone loaded
  bool _pendingRideCompleted = false;
  double? _pendingCompletedFare;
  double? _pendingCompletedDist;
  double? _pendingCompletedFee;
  String? _pendingCompletedDriverName;
  String? _pendingCompletedDriverUpi;

  // Queued PASSENGER_ADDED that arrived before phone loaded
  bool _pendingPassengerAdded = false;

  /// Navigate to RideCompleteScreen, using the dynamically settled fare if available.
  Future<void> _navigateToComplete({
    double? serverFare,
    double? serverDist,
    double? serverFee,
    String? driverName,
    String? driverUpiId,
  }) async {
    if (!mounted) return;
    FareEstimate? estimate;

    final resolvedFare = serverFare ?? _currentFare;
    if (resolvedFare != null) {
      estimate = FareEstimate(
        perPassengerFare: resolvedFare,
        distanceKm: serverDist ?? 0,
        totalFare: resolvedFare,
        convenienceFee: serverFee ?? 0.0,
      );
    } else if (widget.pickupLat != 0.0 && widget.destLat != 0.0) {
      estimate = await RideService.estimateFare(
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        destLat: widget.destLat,
        destLng: widget.destLng,
        passengers: 1,
      );
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RideCompleteScreen(
          ride: widget.ride,
          fareEstimate: estimate,
          riderPickup: widget.pickupName,
          riderDest: widget.destName,
          driverName: driverName ?? widget.ride.driverName,
          driverUpiId: driverUpiId ?? widget.ride.driverUpiId,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Restore actual ride state when resuming an active ride.
    if (widget.ride.status == 'STARTED') {
      _rideStatus = 'STARTED';
    } else if (widget.ride.passengerStatus == 'CONFIRMED') {
      _rideStatus = 'POOL_FORMING_CONFIRMED';
    } else {
      _rideStatus = 'PENDING_ACCEPTANCE';
    }
    _currentFare = widget.ride.fareShare;
    _activeRiderCount = max(1, widget.ride.passengers.length);
    _loadPhone();
    _initRiderLocationTracking();
    _connectWebSocket();
  }

  Future<void> _initRiderLocationTracking() async {
    final pos = await _riderLocationService.getCurrentPosition();
    if (pos != null && mounted) {
      _riderPosition = pos;
      _sendRiderLocation(pos);
    }

    _riderLocationService.startTracking(
      distanceFilter: 10,
      onPosition: (p) {
        if (!mounted) return;
        _riderPosition = p;
        _sendRiderLocation(p);
      },
    );

    _riderLocationTimer?.cancel();
    _riderLocationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_riderPosition != null && _rideStatus != 'STARTED') {
        _sendRiderLocation(_riderPosition!);
      }
    });
  }

  void _sendRiderLocation(gl.Position pos) {
    if (_wsService.isConnected && _rideStatus != 'STARTED') {
      _wsService.sendPassengerLocationUpdate(
        rideId: widget.ride.rideId,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
    }
  }

  Future<void> _loadPhone() async {
    final phone = await ApiService.getPhone();
    if (!mounted) return;
    setState(() => _myPhone = phone);

    // Replay any PASSENGER_ADDED that arrived before phone was ready
    if (_pendingPassengerAdded) {
      _pendingPassengerAdded = false;
      setState(() => _rideStatus = 'POOL_FORMING_CONFIRMED');
    }

    // Process any PASSENGER_DROPPED event that arrived before phone was ready
    if (_pendingDroppedPhone != null) {
      final pendingPhone = _pendingDroppedPhone!;
      final fare = _pendingDroppedFare;
      final dist = _pendingDroppedDist;
      final fee = _pendingDroppedFee;
      final dName = _pendingDroppedDriverName;
      final dUpi = _pendingDroppedDriverUpi;
      _pendingDroppedPhone = null;
      _pendingDroppedFare = null;
      _pendingDroppedDist = null;
      _pendingDroppedFee = null;
      _pendingDroppedDriverName = null;
      _pendingDroppedDriverUpi = null;
      if (pendingPhone == phone) {
        _alreadyDropped = true;
        if (mounted) {
          _navigateToComplete(
            serverFare: fare,
            serverDist: dist,
            serverFee: fee,
            driverName: dName,
            driverUpiId: dUpi,
          );
        }
        return;
      }
    }

    // Process any RIDE_COMPLETED event that arrived before phone was ready
    if (_pendingRideCompleted && !_alreadyDropped) {
      final fare = _pendingCompletedFare;
      final dist = _pendingCompletedDist;
      final fee = _pendingCompletedFee;
      final dName = _pendingCompletedDriverName;
      final dUpi = _pendingCompletedDriverUpi;
      _pendingRideCompleted = false;
      _pendingCompletedFare = null;
      _pendingCompletedDist = null;
      _pendingCompletedFee = null;
      _pendingCompletedDriverName = null;
      _pendingCompletedDriverUpi = null;
      if (mounted) {
        _navigateToComplete(
          serverFare: fare,
          serverDist: dist,
          serverFee: fee,
          driverName: dName,
          driverUpiId: dUpi,
        );
      }
    }
  }

  void _connectWebSocket() {
    _wsService.connect(
      onConnected: () {
        _wsReconnectTimer?.cancel();
        _wsService.subscribeToRide(widget.ride.rideId);
        if (_riderPosition != null && _rideStatus != 'STARTED') {
          _sendRiderLocation(_riderPosition!);
        }
      },
      onDisconnected: () {
        _wsReconnectTimer?.cancel();
        _wsReconnectTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) _connectWebSocket();
        });
      },
    );

    _locationSub?.cancel();
    _locationSub = _wsService.locationUpdates.listen((update) {
      if (mounted) {
        setState(() {
          _driverLat = update.latitude;
          _driverLng = update.longitude;
        });
        _updateDriverOnMap(update.latitude, update.longitude);
      }
    });

    _statusSub?.cancel();
    _statusSub = _wsService.rideStatusUpdates.listen((event) {
      if (!mounted) return;
      switch (event.type) {
        case 'PASSENGER_ADDED':
          // passengerPhone is the identifier — fall back to passengerEmail for legacy backends
          final addedPhone = (event.data['passengerPhone'] ??
              event.data['passengerEmail']) as String?;
          if (_myPhone == null) {
            _pendingPassengerAdded = true;
          } else if (addedPhone == null || addedPhone == _myPhone) {
            setState(() => _rideStatus = 'POOL_FORMING_CONFIRMED');
          }
          setState(() => _activeRiderCount = max(_activeRiderCount + 1, 2));
          break;
        case 'PASSENGER_LEFT':
          setState(() => _activeRiderCount = max(1, _activeRiderCount - 1));
          break;
        case 'FARE_UPDATED':
          final targetPhone = (event.data['passengerPhone'] ??
              event.data['passengerEmail']) as String?;
          final newFare = (event.data['fareAmount'] as num?)?.toDouble();
          final count = (event.data['activePassengers'] as num?)?.toInt();
          if (count != null) {
            setState(() => _activeRiderCount = count);
          }
          if (_myPhone != null && targetPhone == _myPhone && newFare != null) {
            setState(() => _currentFare = newFare);
          }
          break;
        case 'DRIVER_ARRIVED':
          setState(() => _driverArrived = true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your driver has arrived at pickup!'),
              backgroundColor: IniatoColors.primaryGreen,
            ),
          );
          break;
        case 'RIDE_STARTED':
          setState(() {
            _rideStatus = 'STARTED';
            _driverArrived = false;
          });
          _drawRoute();
          break;
        case 'RIDE_CANCELLED':
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ride was cancelled by the system'),
                backgroundColor: Colors.red,
              ),
            );
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainNavScreen()),
              (route) => false,
            );
          }
          break;
        case 'PASSENGER_DROPPED':
          final droppedPhone = (event.data['passengerPhone'] ??
              event.data['passengerEmail']) as String?;
          final fare = (event.data['fareAmount'] as num?)?.toDouble();
          final dist = (event.data['distanceKm'] as num?)?.toDouble();
          final fee = (event.data['convenienceFee'] as num?)?.toDouble();
          final dName = event.data['driverName']?.toString();
          final dUpi = event.data['driverUpiId']?.toString();
          // null identifier = broadcast drop → navigate all riders
          if (droppedPhone == null) {
            _alreadyDropped = true;
            _navigateToComplete(
              serverFare: fare,
              serverDist: dist,
              serverFee: fee,
              driverName: dName,
              driverUpiId: dUpi,
            );
          } else if (_myPhone == null) {
            _pendingDroppedPhone = droppedPhone;
            _pendingDroppedFare = fare;
            _pendingDroppedDist = dist;
            _pendingDroppedFee = fee;
            _pendingDroppedDriverName = dName;
            _pendingDroppedDriverUpi = dUpi;
          } else if (droppedPhone == _myPhone) {
            _alreadyDropped = true;
            _navigateToComplete(
              serverFare: fare,
              serverDist: dist,
              serverFee: fee,
              driverName: dName,
              driverUpiId: dUpi,
            );
          }
          break;
        case 'RIDE_COMPLETED':
          if (_alreadyDropped) break;
          final completedPhone = (event.data['passengerPhone'] ??
              event.data['passengerEmail']) as String?;
          final completedFare = (event.data['fareAmount'] as num?)?.toDouble();
          final completedDist = (event.data['distanceKm'] as num?)?.toDouble();
          final completedFee =
              (event.data['convenienceFee'] as num?)?.toDouble();
          final completedDriverName = event.data['driverName']?.toString();
          final completedDriverUpi = event.data['driverUpiId']?.toString();
          if (completedPhone != null &&
              _myPhone != null &&
              completedPhone != _myPhone) break;
          if (completedPhone != null && _myPhone == null) {
            _pendingRideCompleted = true;
            _pendingCompletedFare = completedFare;
            _pendingCompletedDist = completedDist;
            _pendingCompletedFee = completedFee;
            _pendingCompletedDriverName = completedDriverName;
            _pendingCompletedDriverUpi = completedDriverUpi;
            break;
          }
          _navigateToComplete(
            serverFare: completedFare,
            serverDist: completedDist,
            serverFee: completedFee,
            driverName: completedDriverName,
            driverUpiId: completedDriverUpi,
          );
          break;
      }
    });
  }

  void _updateDriverOnMap(double lat, double lng) {
    if (!mounted || (lat == 0.0 && lng == 0.0)) return;
    _rebuildMarkers();

    if (_mapController == null) return;
    // Only auto-fit bounds the first time we hear from the driver so we don't
    // fight the user's pan/zoom on every GPS tick.
    if (_hasFittedDriverBounds) return;
    _hasFittedDriverBounds = true;

    final allLats = [lat, widget.pickupLat, widget.destLat]
        .where((v) => v != 0.0)
        .toList();
    final allLngs = [lng, widget.pickupLng, widget.destLng]
        .where((v) => v != 0.0)
        .toList();
    if (allLats.length >= 2 && allLngs.length >= 2) {
      final minLat = allLats.reduce(min);
      final maxLat = allLats.reduce(max);
      final minLng = allLngs.reduce(min);
      final maxLng = allLngs.reduce(max);
      if (minLat != maxLat || minLng != maxLng) {
        final bounds = LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        );
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 60),
        );
        return;
      }
    }
    _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15.0),
    );
  }

  void _rebuildMarkers() {
    final next = <Marker>{};
    if (widget.pickupLat != 0.0 && widget.pickupLng != 0.0) {
      next.add(Marker(
        markerId: const MarkerId('pickup'),
        position: LatLng(widget.pickupLat, widget.pickupLng),
        infoWindow: InfoWindow(title: widget.pickupName),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ));
    }
    if (widget.destLat != 0.0 && widget.destLng != 0.0) {
      next.add(Marker(
        markerId: const MarkerId('destination'),
        position: LatLng(widget.destLat, widget.destLng),
        infoWindow: InfoWindow(title: widget.destName),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      ));
    }
    if (_driverLat != null && _driverLng != null) {
      next.add(Marker(
        markerId: const MarkerId('driver'),
        position: LatLng(_driverLat!, _driverLng!),
        infoWindow: const InfoWindow(title: 'Shared Auto'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ));
    }
    if (mounted) {
      setState(() {
        _markers
          ..clear()
          ..addAll(next);
      });
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _rebuildMarkers();
    if (widget.pickupLat != 0.0 && widget.destLat != 0.0) {
      _drawRoutePolyline();
    }
  }

  /// Called on RIDE_STARTED — ensures the route polyline is drawn.
  void _drawRoute() {
    _routeDrawn = false;
    if (_mapController != null &&
        widget.pickupLat != 0.0 &&
        widget.destLat != 0.0) {
      _drawRoutePolyline();
    }
  }

  /// Fetch turn-by-turn geometry from Google Directions API and render a polyline.
  Future<void> _drawRoutePolyline() async {
    if (_routeDrawn) return;
    _routeDrawn = true;
    try {
      final url = Uri.parse(
        '${ApiConfig.googleDirectionsBase}'
        '?origin=${widget.pickupLat},${widget.pickupLng}'
        '&destination=${widget.destLat},${widget.destLng}'
        '&mode=driving&key=${ApiConfig.googleMapsApiKey}',
      );
      List<LatLng> points = [];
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

      if (points.isEmpty) {
        points = [
          LatLng(widget.pickupLat, widget.pickupLng),
          LatLng(widget.destLat, widget.destLng),
        ];
      }

      if (!mounted) return;
      setState(() {
        _polylines
          ..clear()
          ..add(Polyline(
            polylineId: const PolylineId('route'),
            points: points,
            color: IniatoColors.brandGreen,
            width: 5,
          ));
      });

      if (_mapController != null && points.isNotEmpty) {
        final lats = points.map((p) => p.latitude).toList();
        final lngs = points.map((p) => p.longitude).toList();
        final bounds = LatLngBounds(
          southwest: LatLng(lats.reduce(min), lngs.reduce(min)),
          northeast: LatLng(lats.reduce(max), lngs.reduce(max)),
        );
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 60),
        );
      }
    } catch (_) {
      _routeDrawn = false;
    }
  }

  Future<void> _cancelRide() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Ride?'),
        content: const Text(
          'Are you sure you want to leave this shared ride? '
          'You may be charged a cancellation fee.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Leave', style: TextStyle(color: IniatoTheme.error)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isCancelling = true);
    try {
      final result = await RideService.leaveRide(widget.ride.rideId);
      if (!mounted) return;
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not leave ride. Please try again.')),
        );
        return;
      }
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to leave ride')),
        );
      }
    }
    if (mounted) setState(() => _isCancelling = false);
  }

  Future<void> _requestDropOff() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Drop-off?'),
        content: const Text(
          'This will notify the driver that you want to be dropped off '
          'at the next safe stop.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Yes, Drop me off',
                style: TextStyle(color: IniatoTheme.green)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isRequestingDropOff = true);
    try {
      final success = await RideService.requestDropOff(widget.ride.rideId);
      if (mounted) {
        if (success) {
          setState(() => _dropOffRequested = true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Drop-off requested! Driver has been notified.'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to request drop-off')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error requesting drop-off')),
        );
      }
    }
    if (mounted) setState(() => _isRequestingDropOff = false);
  }

  @override
  void dispose() {
    _locationSub?.cancel();
    _statusSub?.cancel();
    _wsReconnectTimer?.cancel();
    _riderLocationTimer?.cancel();
    _riderLocationService.dispose();
    _wsService.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isConfirmed = _rideStatus == 'POOL_FORMING_CONFIRMED';
    final isInProgress = _rideStatus == 'STARTED';

    return Scaffold(
      backgroundColor: IniatoColors.background,
      body: Stack(
        children: [
          // ─── Upper Map Area ───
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
                      target: widget.pickupLat != 0.0
                          ? LatLng(widget.pickupLat, widget.pickupLng)
                          : const LatLng(12.3051, 76.6551),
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

          // ─── Top-Left Floating Official Logo ───
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            child: const IniatoLogo(height: 42, floatingCard: true),
          ),

          // ─── Top-Right Live / Status Pill ───
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isInProgress
                    ? IniatoColors.primaryGreen
                    : isConfirmed
                        ? IniatoColors.brandGreen
                        : IniatoColors.softOrange,
                borderRadius: BorderRadius.circular(IniatoRadius.pill),
                boxShadow: IniatoShadows.floating,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isInProgress
                        ? Icons.electric_rickshaw_rounded
                        : isConfirmed
                            ? Icons.check_circle_rounded
                            : Icons.hourglass_top_rounded,
                    color: (isInProgress || isConfirmed)
                        ? Colors.white
                        : const Color(0xFFB4690E),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _driverLat != null && isInProgress
                        ? 'LIVE'
                        : isInProgress
                            ? 'On trip'
                            : isConfirmed
                                ? 'Confirmed'
                                : 'Waiting...',
                    style: IniatoTypography.caption.copyWith(
                      color: (isInProgress || isConfirmed)
                          ? Colors.white
                          : const Color(0xFFB4690E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Bottom Rounded Sheet (03-rides-and-driver.png middle) ───
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.62,
              ),
              child: SingleChildScrollView(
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
                      Text(
                        isInProgress
                            ? 'Ride in progress'
                            : isConfirmed
                                ? 'Driver confirmed'
                                : 'Waiting for driver',
                        style: IniatoTypography.screenHeading,
                      ),
                      const SizedBox(height: 14),

                      // Mint destination summary pill
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: IniatoColors.lightMint,
                          borderRadius:
                              BorderRadius.circular(IniatoRadius.button),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: IniatoColors.brandOrange,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: RichText(
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  text: 'To ',
                                  style: IniatoTypography.body.copyWith(
                                    color: IniatoColors.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: widget.destName,
                                      style: IniatoTypography.cardHeading,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Live arrival / ETA banner
                      if (_driverArrived && !isInProgress) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: IniatoColors.softMint,
                            borderRadius:
                                BorderRadius.circular(IniatoRadius.sm),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle_rounded,
                                  color: IniatoColors.primaryGreen, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Driver has arrived at pickup!',
                                style: IniatoTypography.body.copyWith(
                                  color: IniatoColors.primaryGreen,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else if (_etaLabel() != null) ...[
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: IniatoColors.lightMint,
                            borderRadius:
                                BorderRadius.circular(IniatoRadius.sm),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  color: IniatoColors.primaryGreen, size: 17),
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

                      // Driver row & call button
                      IniatoDriverCard(
                        driverName: widget.ride.driverName ??
                            widget.ride.driverPhone ??
                            'Shared Auto Driver',
                        vehicleNumber: widget.ride.vehicleNumber,
                        onCallTap: _callDriver,
                      ),

                      const SizedBox(height: 12),

                      // Co-riders & vehicle info pill
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: IniatoColors.lightMint,
                          borderRadius:
                              BorderRadius.circular(IniatoRadius.button),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.electric_rickshaw_outlined,
                              color: IniatoColors.primaryGreen,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${widget.pickupName} → ${widget.destName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IniatoTypography.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(IniatoRadius.pill),
                              ),
                              child: Text(
                                '$_activeRiderCount ${_activeRiderCount == 1 ? 'rider' : 'riders'}',
                                style: IniatoTypography.caption.copyWith(
                                  color: IniatoColors.primaryGreen,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_currentFare != null) ...[
                        const SizedBox(height: 12),
                        IniatoFareCard(
                          label: 'Your fare',
                          amountText: '₹${_currentFare!.toStringAsFixed(0)}',
                        ),
                      ],

                      // Boarding OTP until ride starts
                      if (!isInProgress) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: IniatoColors.softOrange,
                            borderRadius:
                                BorderRadius.circular(IniatoRadius.button),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pin_outlined,
                                color: IniatoColors.brandOrange,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ride ID',
                                      style: IniatoTypography.cardHeading,
                                    ),
                                    Text(
                                      'Share with driver at pickup',
                                      style: IniatoTypography.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '#${widget.ride.rideId}',
                                style: IniatoTypography.sectionHeading.copyWith(
                                  color: IniatoColors.primaryGreen,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Primary CTA + SOS
                      Row(
                        children: [
                          Expanded(
                            child: isInProgress
                                ? IniatoButton(
                                    label: _dropOffRequested
                                        ? 'Drop-off requested ✓'
                                        : 'Request drop-off',
                                    onPressed: _dropOffRequested
                                        ? null
                                        : () => _requestDropOff(),
                                    isLoading: _isRequestingDropOff,
                                    height: 54,
                                  )
                                : IniatoButton(
                                    label: 'Leave ride',
                                    onPressed: _cancelRide,
                                    isLoading: _isCancelling,
                                    outlined: true,
                                    height: 52,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          InkWell(
                            onTap: _triggerSos,
                            borderRadius:
                                BorderRadius.circular(IniatoRadius.button),
                            child: Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: IniatoColors.softError,
                                borderRadius:
                                    BorderRadius.circular(IniatoRadius.button),
                              ),
                              child: const Icon(
                                Icons.sos_rounded,
                                color: IniatoColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
