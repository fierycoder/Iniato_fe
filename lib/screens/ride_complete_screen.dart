import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/fare_estimate.dart';
import '../models/ride.dart';
import '../services/ride_service.dart';
import '../widgets/fare_breakdown.dart';
import '../widgets/iniato_button.dart';
import '../widgets/iniato_components.dart';
import '../widgets/iniato_illustrations.dart';
import 'main_nav_screen.dart';

/// Post-ride arrival & rating screen — Concept C.
class RideCompleteScreen extends StatefulWidget {
  final Ride ride;
  final FareEstimate? fareEstimate;
  final String? riderPickup;
  final String? riderDest;

  const RideCompleteScreen({
    super.key,
    required this.ride,
    this.fareEstimate,
    this.riderPickup,
    this.riderDest,
  });

  @override
  State<RideCompleteScreen> createState() => _RideCompleteScreenState();
}

class _RideCompleteScreenState extends State<RideCompleteScreen>
    with SingleTickerProviderStateMixin {
  int _rating = 0;
  bool _isSubmitting = false;
  late AnimationController _checkController;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  Future<void> _submitAndExit() async {
    setState(() => _isSubmitting = true);
    try {
      if (_rating > 0) {
        await RideService.rateDriver(widget.ride.rideId, _rating);
      }
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not submit rating. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pickup = widget.riderPickup?.isNotEmpty == true
        ? widget.riderPickup!
        : widget.ride.pickupLocation;
    final dest = widget.riderDest?.isNotEmpty == true
        ? widget.riderDest!
        : widget.ride.destination;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 12),

              // Animated success badge + auto illustration
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: _checkController,
                  curve: Curves.easeOutBack,
                ),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                    color: IniatoColors.softMint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: IniatoColors.success,
                    size: 54,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const AutoRickshawIllustration(size: 74),
              const SizedBox(height: 14),
              const Text(
                "You've arrived!",
                style: IniatoTypography.displayHeading,
              ),
              const SizedBox(height: 6),
              const Text(
                'Thanks for riding shared with Iniato',
                style: IniatoTypography.secondary,
              ),
              const SizedBox(height: 24),

              // Route Summary
              Container(
                width: double.infinity,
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
                            pickup,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: IniatoTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 14),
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
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Fare Breakdown + Payment Status
              if (widget.fareEstimate != null) ...[
                FareBreakdownWidget(
                  fare: widget.fareEstimate!,
                  passengers: widget.ride.passengers.isEmpty
                      ? 1
                      : widget.ride.passengers.length,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: IniatoColors.softOrange,
                    borderRadius: BorderRadius.circular(IniatoRadius.sm),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.payments_outlined,
                        color: IniatoColors.brandOrange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Pay driver directly in cash / UPI',
                        style: IniatoTypography.caption.copyWith(
                          color: const Color(0xFFB4690E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Rate Driver Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final filled = index < _rating;
                        return GestureDetector(
                          onTap: () => setState(() => _rating = index + 1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Icon(
                              filled
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 38,
                              color: filled
                                  ? IniatoColors.brandOrange
                                  : IniatoColors.border,
                            ),
                          ),
                        );
                      }),
                    ),
                    if (_rating > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        _rating >= 4
                            ? 'Great ride!'
                            : _rating >= 3
                                ? 'Good ride'
                                : "Thanks for the feedback — we'll improve",
                        style: IniatoTypography.secondary.copyWith(
                          color: IniatoColors.primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              IniatoButton(
                label: 'Return home',
                onPressed: _submitAndExit,
                isLoading: _isSubmitting,
                height: 56,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
