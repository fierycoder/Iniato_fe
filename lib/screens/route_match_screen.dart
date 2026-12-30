import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/direct_ride.dart';
import '../models/fare_estimate.dart';
import '../models/ride_match.dart';
import '../services/direct_ride_service.dart';
import '../services/ride_service.dart';
import '../services/websocket_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import 'direct_ride_screen.dart';
import 'ride_details_screen.dart';

/// Available Rides screen — Concept C (03-rides-and-driver.png left).
class RouteMatchScreen extends StatefulWidget {
  final double pickupLat, pickupLng;
  final double destLat, destLng;
  final String pickupName, destName;

  const RouteMatchScreen({
    super.key,
    required this.pickupLat,
    required this.pickupLng,
    required this.destLat,
    required this.destLng,
    required this.pickupName,
    required this.destName,
  });

  @override
  State<RouteMatchScreen> createState() => _RouteMatchScreenState();
}

class _RouteMatchScreenState extends State<RouteMatchScreen> {
  bool _isLoading = true;
  final List<MatchingRide> _rides = [];
  final List<NearbyDriver> _drivers = [];
  FareEstimate? _fareEstimate;
  DirectFareEstimate? _directEstimate;
  bool _isBookingDirect = false;
  String? _error;

  GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  final Map<int, int> _seatsMap = {};

  final WebSocketService _ws = WebSocketService();
  StreamSubscription<NewRouteEvent>? _newRouteSub;
  StreamSubscription<RouteUpdateEvent>? _routeUpdateSub;

  @override
  void initState() {
    super.initState();
    _findMatches();
    _connectWebSocket();
  }

  @override
  void dispose() {
    _newRouteSub?.cancel();
    _routeUpdateSub?.cancel();
    _ws.dispose();
    super.dispose();
  }

  void _connectWebSocket() {
    _ws.connect(
      onConnected: () {
        _ws.subscribeToRouteAvailability();
        _ws.subscribeToRouteUpdates();
        _newRouteSub?.cancel();
        _routeUpdateSub?.cancel();
        _newRouteSub = _ws.newRouteUpdates.listen(_onNewRoute);
        _routeUpdateSub = _ws.routeUpdateEvents.listen(_onRouteUpdate);
      },
    );
  }

  void _onNewRoute(NewRouteEvent event) {
    if (!mounted) return;
    if (!_isDirectionMatch(event)) return;
    final rideId = event.rideId;
    if (rideId == null) return;
    if (_rides.any((r) => r.rideId == rideId)) return;

    final newRide = MatchingRide(
      rideId: rideId,
      pickupLocation: event.originAddress ?? 'Origin',
      destination: event.destinationAddress ?? 'Destination',
      status: 'POOL_FORMING',
      driverName: event.driverPhone ?? 'Driver',
      passengerNames: const [],
    );

    if (event.availableSeats != null) {
      _seatsMap[rideId] = event.availableSeats!;
    }

    final wasEmpty = _rides.isEmpty && _drivers.isEmpty;
    if (wasEmpty) {
      setState(() => _rides.insert(0, newRide));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _listKey.currentState
            ?.insertItem(0, duration: const Duration(milliseconds: 350));
      });
    } else {
      _rides.insert(0, newRide);
      _listKey.currentState
          ?.insertItem(0, duration: const Duration(milliseconds: 350));
    }
  }

  void _onRouteUpdate(RouteUpdateEvent event) {
    if (!mounted) return;

    if (event.type == 'ROUTE_CANCELLED') {
      _removeRideCard(rideId: event.rideId, routeId: event.routeId);
      return;
    }

    if (event.rideId == null) return;
    final seats = event.availableSeats ?? 0;
    setState(() => _seatsMap[event.rideId!] = seats);

    if (seats <= 0) {
      _removeRideCard(rideId: event.rideId);
    }
  }

  void _removeRideCard({int? rideId, int? routeId}) {
    final idx = _rides.indexWhere((r) => rideId != null && r.rideId == rideId);
    if (idx < 0) return;

    final removed = _rides[idx];
    _rides.removeAt(idx);
    _seatsMap.remove(rideId);

    final listIdx = idx + 1;
    _listKey.currentState?.removeItem(
      listIdx,
      (context, animation) => _animatedRideCard(removed, animation),
      duration: const Duration(milliseconds: 300),
    );

    if (_rides.isEmpty) {
      Future.delayed(const Duration(milliseconds: 320), () {
        if (mounted) setState(() {});
      });
    }
  }

  bool _isDirectionMatch(NewRouteEvent event) {
    final oLat = event.originLat;
    final oLng = event.originLng;
    final dLat = event.destinationLat;
    final dLng = event.destinationLng;
    if (oLat == null || oLng == null || dLat == null || dLng == null) {
      return true;
    }

    final cosLat = cos((oLat + dLat) / 2 * pi / 180);
    final rVecLat = dLat - oLat;
    final rVecLng = (dLng - oLng) * cosLat;
    final pVecLat = widget.destLat - widget.pickupLat;
    final pVecLng = (widget.destLng - widget.pickupLng) * cosLat;

    final rMag = sqrt(rVecLat * rVecLat + rVecLng * rVecLng);
    final pMag = sqrt(pVecLat * pVecLat + pVecLng * pVecLng);
    if (rMag < 1e-9 || pMag < 1e-9) return false;

    final cosAngle = ((rVecLat * pVecLat + rVecLng * pVecLng) / (rMag * pMag))
        .clamp(-1.0, 1.0);
    return acos(cosAngle) * 180 / pi <= 60.0;
  }

  Future<void> _findMatches() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        RideService.findMatches(
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destLat: widget.destLat,
          destLng: widget.destLng,
          pickupLocation: widget.pickupName,
          destination: widget.destName,
        ),
        RideService.estimateFare(
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destLat: widget.destLat,
          destLng: widget.destLng,
          passengers: 1,
        ),
        DirectRideService.estimateDetailed(
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destLat: widget.destLat,
          destLng: widget.destLng,
          pickupName: widget.pickupName,
          destName: widget.destName,
        ),
      ]);

      if (mounted) {
        final matchResponse = results[0] as RideMatchResponse?;
        setState(() {
          _rides
            ..clear()
            ..addAll(matchResponse?.matchingRides ?? []);
          _drivers
            ..clear()
            ..addAll(matchResponse?.nearbyDrivers ?? []);
          _fareEstimate = results[1] as FareEstimate?;
          _directEstimate = results[2] as DirectFareEstimate?;
          _seatsMap.clear();
          for (final r in _rides) {
            if (r.availableSeats != null) {
              _seatsMap[r.rideId] = r.availableSeats!;
            }
          }
          _listKey = GlobalKey<AnimatedListState>();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Error finding rides');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Clean white header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: IniatoColors.textPrimary,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'Available rides',
                      style: IniatoTypography.screenHeading,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: IniatoColors.primaryGreen,
                    ),
                    tooltip: 'Refresh',
                    onPressed: _findMatches,
                  ),
                ],
              ),
            ),

            // Mint route summary card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildRouteSummaryCard(),
            ),
            const SizedBox(height: 12),

            // Body list
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: IniatoColors.lightMint,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
      ),
      child: Row(
        children: [
          const IniatoRouteIndicator(lineHeight: 22, nodeSize: 13),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.pickupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IniatoTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.destName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IniatoTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (_fareEstimate != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: IniatoColors.border),
              ),
              child: Text(
                '${_fareEstimate!.distanceKm.toStringAsFixed(1)} km',
                style: IniatoTypography.caption.copyWith(
                  color: IniatoColors.primaryGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _bookDirectRide() async {
    setState(() => _isBookingDirect = true);
    try {
      final ride = await DirectRideService.requestDirectRide(
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        destLat: widget.destLat,
        destLng: widget.destLng,
        pickupName: widget.pickupName,
        destName: widget.destName,
      );
      if (!mounted) return;
      if (ride != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => DirectRideScreen(ride: ride)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not request point-to-point ride')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error connecting to server')),
        );
      }
    } finally {
      if (mounted) setState(() => _isBookingDirect = false);
    }
  }

  Widget _buildDirectRideCard() {
    final fare = _directEstimate?.perPassengerFare;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: IniatoColors.lightMint,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.brandGreen, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AutoRickshawIllustration(size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Private auto',
                          style: IniatoTypography.cardHeading,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: IniatoColors.softOrange,
                            borderRadius:
                                BorderRadius.circular(IniatoRadius.pill),
                          ),
                          child: Text(
                            'Point-to-point',
                            style: IniatoTypography.caption.copyWith(
                              color: const Color(0xFFB4690E),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Direct pickup to drop-off, no sharing',
                      style: IniatoTypography.caption,
                    ),
                  ],
                ),
              ),
              if (fare != null) ...[
                const SizedBox(width: 8),
                Text(
                  '₹${fare.toStringAsFixed(0)}',
                  style: IniatoTypography.fare,
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          IniatoButton(
            label: 'Book point-to-point',
            height: 48,
            isLoading: _isBookingDirect,
            onPressed: _bookDirectRide,
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child:
            IniatoLoadingIndicator(message: 'Finding shared autos near you...'),
      );
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Something went wrong',
        subtitle: _error!,
        action: IniatoButton(
          label: 'Retry',
          onPressed: _findMatches,
          outlined: true,
          width: 160,
        ),
      );
    }
    if (_rides.isEmpty && _drivers.isEmpty) {
      return SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 8),
            _buildDirectRideCard(),
            EmptyState(
              icon: Icons.electric_rickshaw_outlined,
              title: 'No shared autos yet',
              subtitle:
                  'Book a private point-to-point auto above, or refresh to check for shared routes.',
              action: IniatoButton(
                label: 'Refresh',
                onPressed: _findMatches,
                outlined: true,
                width: 160,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        _buildDirectRideCard(),
        Expanded(child: _buildAnimatedList()),
      ],
    );
  }

  Widget _buildAnimatedList() {
    return AnimatedList(
      key: _listKey,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      initialItemCount: _itemCount,
      itemBuilder: (context, index, animation) => _buildItem(index, animation),
    );
  }

  int get _itemCount {
    int count = 0;
    if (_rides.isNotEmpty) count += 1 + _rides.length;
    if (_drivers.isNotEmpty) count += 1 + _drivers.length;
    return count;
  }

  Widget _buildItem(int index, Animation<double> animation) {
    int cursor = 0;

    if (_rides.isNotEmpty) {
      if (index == cursor) {
        final count = _rides.length;
        return _sectionHeader(
          '$count shared ${count == 1 ? 'auto' : 'autos'}',
          animation,
        );
      }
      cursor++;
      if (index < cursor + _rides.length) {
        final ride = _rides[index - cursor];
        return _animatedRideCard(ride, animation);
      }
      cursor += _rides.length;
    }

    if (_drivers.isNotEmpty) {
      if (index == cursor) {
        return _sectionHeader('Nearby autos', animation);
      }
      cursor++;
      if (index < cursor + _drivers.length) {
        return _buildDriverCard(_drivers[index - cursor]);
      }
    }

    return const SizedBox.shrink();
  }

  Widget _sectionHeader(String title, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 4),
        child: Text(title, style: IniatoTypography.sectionHeading),
      ),
    );
  }

  Widget _animatedRideCard(MatchingRide ride, Animation<double> animation) {
    return SlideTransition(
      position: animation.drive(
        Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
      ),
      child: FadeTransition(
        opacity: animation.drive(CurveTween(curve: Curves.easeIn)),
        child: _buildRideCard(ride),
      ),
    );
  }

  void _openRideDetails(MatchingRide ride) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideDetailsScreen(
          ride: ride,
          fareEstimate: _fareEstimate,
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destLat: widget.destLat,
          destLng: widget.destLng,
          pickupName: widget.pickupName,
          destName: widget.destName,
        ),
      ),
    );
  }

  Widget _buildRideCard(MatchingRide ride) {
    final seats = _seatsMap[ride.rideId] ?? ride.availableSeats ?? 2;
    final isFull = seats <= 0;
    final totalSeats = max(4, seats + ride.coRiderCount);
    final driverName = ride.driverName ?? 'Driver';
    final initials = driverName.trim().isNotEmpty
        ? driverName
            .trim()
            .split(RegExp(r'\s+'))
            .where((e) => e.isNotEmpty)
            .map((e) => e[0])
            .take(2)
            .join()
            .toUpperCase()
        : 'D';

    return Opacity(
      opacity: isFull ? 0.55 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(IniatoRadius.card),
          border: Border.all(
            color: isFull ? IniatoColors.border : IniatoColors.brandGreen,
            width: 1.5,
          ),
          boxShadow: IniatoShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Auto illustration + "Shared auto" + fare/seat
            Row(
              children: [
                const AutoRickshawIllustration(size: 72),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Shared auto',
                        style: IniatoTypography.cardHeading,
                      ),
                      const SizedBox(height: 4),
                      if (_fareEstimate != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₹${_fareEstimate!.perPassengerFare.toStringAsFixed(0)}',
                              style: IniatoTypography.fare,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              '/ seat',
                              style: IniatoTypography.secondary,
                            ),
                          ],
                        )
                      else
                        const Text(
                          'Fare calculated on join',
                          style: IniatoTypography.secondary,
                        ),
                      if (_fareEstimate != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Estimated fare',
                          style:
                              IniatoTypography.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: IniatoColors.border),
            ),

            // Driver + live seat occupancy
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: IniatoColors.softMint,
                  child: Text(
                    initials,
                    style: IniatoTypography.caption.copyWith(
                      color: IniatoColors.primaryGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    driverName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: IniatoTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IniatoSeatIndicator(
                  availableSeats: seats,
                  totalSeats: totalSeats,
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Request seat CTA
            IniatoButton(
              label: isFull ? 'Auto full' : 'Request seat',
              height: 48,
              onPressed: isFull ? null : () => _openRideDetails(ride),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverCard(NearbyDriver driver) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: IniatoColors.softMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.electric_rickshaw_outlined,
              color: IniatoColors.primaryGreen,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Driver #${driver.driverId}',
                  style: IniatoTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${driver.distanceKm} km away',
                  style: IniatoTypography.caption,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: IniatoColors.softMint,
              borderRadius: BorderRadius.circular(IniatoRadius.pill),
            ),
            child: Text(
              'Nearby',
              style: IniatoTypography.caption.copyWith(
                color: IniatoColors.primaryGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
