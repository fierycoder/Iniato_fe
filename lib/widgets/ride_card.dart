import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/design_system.dart';
import '../models/ride.dart';
import 'iniato_components.dart';
import 'status_badge.dart';

/// Card displaying ride summary — Concept C.
class RideCard extends StatelessWidget {
  final Ride ride;
  final VoidCallback? onTap;

  const RideCard({super.key, required this.ride, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(IniatoRadius.card),
          border: Border.all(color: IniatoColors.border),
          boxShadow: IniatoShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusBadge(status: ride.status),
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
                        ride.pickupLocation,
                        style: IniatoTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        ride.destination,
                        style: IniatoTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (ride.passengers.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.people_outline_rounded,
                    size: 16,
                    color: IniatoColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${ride.passengers.length} ${ride.passengers.length == 1 ? 'rider' : 'riders'}',
                    style: IniatoTypography.caption,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
