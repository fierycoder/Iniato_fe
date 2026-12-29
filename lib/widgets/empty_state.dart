import 'package:flutter/material.dart';
import '../config/design_system.dart';

/// Reusable empty state widget (Concept C).
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: IniatoColors.softMint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: IniatoColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: IniatoTypography.sectionHeading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: IniatoTypography.secondary,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
