import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/fare_estimate.dart';
import '../models/ride.dart';
import '../models/ride_match.dart';
import '../services/ride_service.dart';
import '../widgets/fare_breakdown.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import 'active_ride_screen.dart';

/// Confirm and book a ride — Concept C.
class RideDetailsScreen extends StatefulWidget {
  final MatchingRide ride;
  final FareEstimate? fareEstimate;
  final double pickupLat, pickupLng;
  final double destLat, destLng;
  final String pickupName, destName;

  const RideDetailsScreen({
    super.key,
    required this.ride,
    this.fareEstimate,
    required this.pickupLat,
    required this.pickupLng,
    required this.destLat,
    required this.destLng,
    required this.pickupName,
    required this.destName,
  });

  @override
  State<RideDetailsScreen> createState() => _RideDetailsScreenState();
}

class _RideDetailsScreenState extends State<RideDetailsScreen> {
  bool _isBooking = false;
  String _selectedPayment = 'CASH';

  Future<void> _confirmRide() async {
    setState(() => _isBooking = true);
    try {
      final ride = await RideService.requestRide(RideRequestDTO(
        rideId: widget.ride.rideId,
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        destLat: widget.destLat,
        destLng: widget.destLng,
        pickupLocation: widget.pickupName,
        destination: widget.destName,
      ));

      if (!mounted) return;

      if (ride != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ActiveRideScreen(
              ride: ride,
              pickupName: widget.pickupName,
              destName: widget.destName,
              pickupLat: widget.pickupLat,
              pickupLng: widget.pickupLng,
              destLat: widget.destLat,
              destLng: widget.destLng,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to book ride')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error connecting to server')),
        );
      }
    }
    if (mounted) setState(() => _isBooking = false);
  }

  @override
  Widget build(BuildContext context) {
    final driverName = widget.ride.driverName ?? 'Driver';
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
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
                  const Text(
                    'Confirm seat',
                    style: IniatoTypography.screenHeading,
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Route Summary Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: IniatoColors.lightMint,
                        borderRadius: BorderRadius.circular(IniatoRadius.card),
                      ),
                      child: Row(
                        children: [
                          const IniatoRouteIndicator(
                              lineHeight: 28, nodeSize: 13),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PICKUP',
                                  style: IniatoTypography.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                Text(
                                  widget.pickupName,
                                  style: IniatoTypography.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'DROP-OFF',
                                  style: IniatoTypography.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                Text(
                                  widget.destName,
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
                    const SizedBox(height: 16),

                    // Driver & Vehicle Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(IniatoRadius.card),
                        border: Border.all(color: IniatoColors.border),
                        boxShadow: IniatoShadows.card,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: IniatoColors.softMint,
                            child: Text(
                              initials,
                              style: IniatoTypography.cardHeading.copyWith(
                                color: IniatoColors.primaryGreen,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  driverName,
                                  style: IniatoTypography.cardHeading,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: IniatoColors.brandOrange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Shared Auto',
                                      style: IniatoTypography.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: IniatoColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Icon(
                                      Icons.people_outline_rounded,
                                      size: 16,
                                      color: IniatoColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${widget.ride.coRiderCount} co-riders',
                                      style: IniatoTypography.caption,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const AutoRickshawIllustration(size: 56),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Co-riders
                    if (widget.ride.passengerNames.isNotEmpty) ...[
                      const Text(
                        'Co-riders',
                        style: IniatoTypography.sectionHeading,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.ride.passengerNames.map((name) {
                          return Chip(
                            avatar: const CircleAvatar(
                              backgroundColor: IniatoColors.primaryGreen,
                              child: Icon(
                                Icons.person_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                            label: Text(name, style: IniatoTypography.caption),
                            backgroundColor: IniatoColors.lightMint,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Fare Breakdown
                    if (widget.fareEstimate != null) ...[
                      const Text(
                        'Estimated fare',
                        style: IniatoTypography.sectionHeading,
                      ),
                      const SizedBox(height: 8),
                      FareBreakdownWidget(
                        fare: widget.fareEstimate!,
                        passengers: widget.ride.coRiderCount + 1,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Payment Method
                    const Text(
                      'Payment method',
                      style: IniatoTypography.sectionHeading,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: ['CASH', 'UPI', 'WALLET'].map((method) {
                        final selected = _selectedPayment == method;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setState(() => _selectedPayment = method),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: EdgeInsets.only(
                                right: method != 'WALLET' ? 10 : 0,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: selected
                                    ? IniatoColors.softMint
                                    : Colors.white,
                                borderRadius:
                                    BorderRadius.circular(IniatoRadius.button),
                                border: Border.all(
                                  color: selected
                                      ? IniatoColors.primaryGreen
                                      : IniatoColors.border,
                                  width: selected ? 1.8 : 1.2,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    method == 'CASH'
                                        ? Icons.payments_outlined
                                        : method == 'UPI'
                                            ? Icons.account_balance_outlined
                                            : Icons
                                                .account_balance_wallet_outlined,
                                    color: selected
                                        ? IniatoColors.primaryGreen
                                        : IniatoColors.textSecondary,
                                    size: 22,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    method[0] +
                                        method.substring(1).toLowerCase(),
                                    style: IniatoTypography.caption.copyWith(
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? IniatoColors.primaryGreen
                                          : IniatoColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),

                    IniatoButton(
                      label: 'Confirm seat',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: _confirmRide,
                      isLoading: _isBooking,
                      height: 56,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
