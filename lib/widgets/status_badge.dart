import 'package:flutter/material.dart';
import '../config/design_system.dart';

/// Color-coded status badge for ride/route status (Concept C).
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: BorderRadius.circular(IniatoRadius.pill),
      ),
      child: Text(
        _label,
        style: IniatoTypography.caption.copyWith(
          color: _textColor,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  String get _label {
    switch (status) {
      case 'POOL_FORMING':
        return 'Finding riders';
      case 'IN_PROGRESS':
      case 'ACTIVE':
        return 'In progress';
      case 'COMPLETED':
        return 'Completed';
      case 'CANCELLED':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color get _bgColor {
    switch (status) {
      case 'POOL_FORMING':
        return IniatoColors.softOrange;
      case 'IN_PROGRESS':
      case 'ACTIVE':
      case 'COMPLETED':
        return IniatoColors.softMint;
      case 'CANCELLED':
        return IniatoColors.softError;
      default:
        return IniatoColors.background;
    }
  }

  Color get _textColor {
    switch (status) {
      case 'POOL_FORMING':
        return const Color(0xFFB4690E);
      case 'IN_PROGRESS':
      case 'ACTIVE':
      case 'COMPLETED':
        return IniatoColors.primaryGreen;
      case 'CANCELLED':
        return IniatoColors.error;
      default:
        return IniatoColors.textSecondary;
    }
  }
}
