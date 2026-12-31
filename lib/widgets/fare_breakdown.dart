import 'package:flutter/material.dart';
import '../config/design_system.dart';
import '../models/fare_estimate.dart';
import 'ride_payment_card.dart';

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
          if (fare.distanceKm > 0) ...[
            _buildRow('Distance', '${fare.distanceKm.toStringAsFixed(1)} km'),
            const Divider(height: 18, color: IniatoColors.border),
          ],
          if (fare.totalFare > fare.perPassengerFare + 0.01) ...[
            _buildRow('Pool total', formatInr(fare.totalFare)),
            const Divider(height: 18, color: IniatoColors.border),
          ],
          _buildRow(
            'Your share ($passengers ${passengers == 1 ? 'rider' : 'riders'})',
            formatInr(fare.perPassengerFare),
            isHighlighted: true,
          ),
          if (fare.convenienceFee > 0) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Includes ${formatInr(fare.convenienceFee)} platform fee (already included)',
                style: IniatoTypography.caption.copyWith(
                  color: IniatoColors.textSecondary,
                ),
              ),
            ),
          ],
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
