import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/design_system.dart';
import '../models/direct_ride.dart';
import '../models/ride.dart';
import '../services/direct_ride_service.dart';
import '../services/ride_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/iniato_components.dart';
import 'direct_ride_screen.dart';

/// Displays all rides the authenticated passenger has ever been part of — Concept C.
class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  List<Ride> _rides = [];
  List<DirectRide> _directRides = [];
  bool _isLoading = true;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadRides();
  }

  Future<void> _loadRides() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        RideService.getMyRides(),
        DirectRideService.getMyDirectRides(),
      ]);
      if (mounted) {
        setState(() {
          _rides = results[0] as List<Ride>;
          _directRides = results[1] as List<DirectRide>;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  List<DirectRide> get _filteredDirectRides {
    switch (_filter) {
      case 'ACTIVE':
        return _directRides.where((r) => r.isActive).toList();
      case 'COMPLETED':
        return _directRides
            .where((r) => r.status == 'COMPLETED' || r.status == 'CANCELLED')
            .toList();
      default:
        return _directRides;
    }
  }

  List<Ride> get _filteredRides {
    switch (_filter) {
      case 'ACTIVE':
        return _rides.where((r) => r.isActive).toList();
      case 'COMPLETED':
        return _rides
            .where((r) => r.status == 'COMPLETED' || r.status == 'CANCELLED')
            .toList();
      default:
        return _rides;
    }
  }

  Future<void> _cancelRide(Ride ride) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(IniatoRadius.card),
        ),
        title:
            const Text('Cancel Ride?', style: IniatoTypography.sectionHeading),
        content: Text(
          ride.status == 'POOL_FORMING'
              ? 'This will remove you from the ride. Are you sure?'
              : 'This ride is "${ride.statusLabel}". Cancel your participation?',
          style: IniatoTypography.secondary,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: IniatoColors.error,
              minimumSize: const Size(90, 42),
            ),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final ok = await RideService.cancelRide(ride.rideId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Ride cancelled' : 'Could not cancel — try again'),
        backgroundColor: ok ? IniatoColors.primaryGreen : IniatoColors.error,
      ),
    );
    if (ok) _loadRides();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IniatoColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // White header
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'My rides',
                          style: IniatoTypography.screenHeading,
                        ),
                      ),
                      IconButton(
                        onPressed: _loadRides,
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: IniatoColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: ['ALL', 'ACTIVE', 'COMPLETED'].map((f) {
                      final selected = _filter == f;
                      final label = f[0] + f.substring(1).toLowerCase();
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? IniatoColors.primaryGreen
                                  : IniatoColors.lightMint,
                              borderRadius:
                                  BorderRadius.circular(IniatoRadius.pill),
                            ),
                            child: Text(
                              label,
                              style: IniatoTypography.caption.copyWith(
                                color: selected
                                    ? Colors.white
                                    : IniatoColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: IniatoColors.border),

            Expanded(
              child: _isLoading
                  ? const Center(
                      child: IniatoLoadingIndicator(
                          message: 'Loading your rides...'),
                    )
                  : (_filteredRides.isEmpty && _filteredDirectRides.isEmpty)
                      ? EmptyState(
                          icon: Icons.electric_rickshaw_outlined,
                          title: _filter == 'ALL'
                              ? 'No rides yet'
                              : 'No ${_filter.toLowerCase()} rides',
                          subtitle: _filter == 'ALL'
                              ? 'Your shared & point-to-point journeys will appear here.'
                              : 'No rides match this filter.',
                        )
                      : RefreshIndicator(
                          onRefresh: _loadRides,
                          color: IniatoColors.primaryGreen,
                          child: ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              ..._filteredDirectRides.map(_buildDirectRideCard),
                              ..._filteredRides.map(_buildRideCard),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectRideCard(DirectRide ride) {
    final bgColor = _statusBg(ride.status);
    final fgColor = _statusFg(ride.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DirectRideScreen(ride: ride)),
        ).then((_) => _loadRides());
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(IniatoRadius.card),
          border: Border.all(
            color:
                ride.isActive ? IniatoColors.brandGreen : IniatoColors.border,
          ),
          boxShadow: IniatoShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(IniatoRadius.pill),
                  ),
                  child: Text(
                    ride.statusLabel,
                    style: IniatoTypography.caption.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: IniatoColors.softOrange,
                    borderRadius: BorderRadius.circular(IniatoRadius.pill),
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
                const Spacer(),
                if (ride.requestedTime != null)
                  Text(
                    DateFormat('dd MMM, hh:mm a')
                        .format(ride.requestedTime!.toLocal()),
                    style: IniatoTypography.caption,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const IniatoRouteIndicator(lineHeight: 22, nodeSize: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ride.pickupLocationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IniatoTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ride.destinationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: IniatoTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (ride.estimatedFare != null && ride.estimatedFare! > 0) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: IniatoColors.softMint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '₹${ride.estimatedFare!.toStringAsFixed(0)}',
                      style: IniatoTypography.cardHeading.copyWith(
                        color: IniatoColors.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideCard(Ride ride) {
    final bgColor = _statusBg(ride.status);
    final fgColor = _statusFg(ride.status);
    final canCancel = ride.isCancellable;

    final pickup = ride.passengerPickup.isNotEmpty
        ? ride.passengerPickup
        : 'Pickup location';
    final dest =
        ride.passengerDest.isNotEmpty ? ride.passengerDest : 'Destination';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.border),
        boxShadow: IniatoShadows.card,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(IniatoRadius.pill),
                      ),
                      child: Text(
                        ride.passengerStatusLabel,
                        style: IniatoTypography.caption.copyWith(
                          color: fgColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (ride.requestedTime != null)
                      Text(
                        DateFormat('dd MMM, hh:mm a')
                            .format(ride.requestedTime!.toLocal()),
                        style: IniatoTypography.caption,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const IniatoRouteIndicator(lineHeight: 22, nodeSize: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pickup,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: IniatoTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            dest,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: IniatoTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (ride.fareShare != null && ride.fareShare! > 0) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: IniatoColors.softMint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '₹${ride.fareShare!.toStringAsFixed(0)}',
                              style: IniatoTypography.cardHeading.copyWith(
                                color: IniatoColors.primaryGreen,
                              ),
                            ),
                            Text(
                              'fare',
                              style: IniatoTypography.caption.copyWith(
                                fontSize: 10,
                                color: IniatoColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (canCancel) ...[
            const Divider(height: 1, color: IniatoColors.border),
            InkWell(
              onTap: () => _cancelRide(ride),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(IniatoRadius.card),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cancel_outlined,
                      size: 16,
                      color: IniatoColors.error,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      ride.status == 'POOL_FORMING'
                          ? 'Leave ride'
                          : 'Cancel participation',
                      style: IniatoTypography.caption.copyWith(
                        color: IniatoColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _statusBg(String status) {
    switch (status) {
      case 'COMPLETED':
      case 'STARTED':
        return IniatoColors.softMint;
      case 'CANCELLED':
        return IniatoColors.softError;
      default:
        return IniatoColors.softOrange;
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case 'COMPLETED':
      case 'STARTED':
        return IniatoColors.primaryGreen;
      case 'CANCELLED':
        return IniatoColors.error;
      default:
        return const Color(0xFFB4690E);
    }
  }
}
