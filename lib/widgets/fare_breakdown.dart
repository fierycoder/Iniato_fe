import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/fare_estimate.dart';

/// Widget displaying fare breakdown: distance, total, per-passenger share (Concept C).
class FareBreakdownWidget extends StatelessWidget {
  final FareEstimate fare;
  final int passengers;

  const FareBreakdownWidget({
    super.key,
    required this.fare,
    this.passengers = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: IniatoColors.lightMint,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.border),
      ),
      child: Column(
        children: [
          _buildRow('Distance', '${fare.distanceKm.toStringAsFixed(1)} km'),
          const Divider(height: 18, color: IniatoColors.border),
          _buildRow('Total fare', '₹${fare.totalFare.toStringAsFixed(0)}'),
          const Divider(height: 18, color: IniatoColors.border),
          _buildRow(
            'Your share ($passengers ${passengers == 1 ? 'rider' : 'riders'})',
            '₹${fare.perPassengerFare.toStringAsFixed(0)}',
            isHighlighted: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isHighlighted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isHighlighted
              ? IniatoTypography.cardHeading
              : IniatoTypography.secondary,
        ),
        Text(
          value,
          style: isHighlighted
              ? IniatoTypography.fare.copyWith(fontSize: 22)
              : IniatoTypography.body.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
