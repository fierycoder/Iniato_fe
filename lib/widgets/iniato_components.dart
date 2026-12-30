import 'package:flutter/material.dart';
import '../config/design_system.dart';
import 'iniato_illustrations.dart';

/// Official Iniato logo widget using the bundled high-res asset.
class IniatoLogo extends StatelessWidget {
  final double height;
  final bool floatingCard;
  final EdgeInsetsGeometry padding;

  const IniatoLogo({
    super.key,
    this.height = 48,
    this.floatingCard = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      'assets/images/iniato_logo.png',
      height: height,
      fit: BoxFit.contain,
    );

    if (!floatingCard) return img;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: IniatoShadows.floating,
      ),
      child: img,
    );
  }
}

/// Branded green pickup node -> vertical dotted line -> orange destination node.
class IniatoRouteIndicator extends StatelessWidget {
  final double lineHeight;
  final double nodeSize;

  const IniatoRouteIndicator({
    super.key,
    this.lineHeight = 24,
    this.nodeSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RouteNode(color: IniatoColors.primaryGreen, size: nodeSize),
        SizedBox(
          height: lineHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              3,
              (_) => Container(
                width: 3,
                height: 3,
                decoration: BoxDecoration(
                  color: IniatoColors.brandGreen.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        _RouteNode(color: IniatoColors.brandOrange, size: nodeSize),
      ],
    );
  }
}

class _RouteNode extends StatelessWidget {
  final Color color;
  final double size;

  const _RouteNode({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3.5),
      ),
    );
  }
}

/// Visual seat occupancy indicator (filled green icons for occupied/remaining).
class IniatoSeatIndicator extends StatelessWidget {
  final int availableSeats;
  final int totalSeats;
  final bool showLabel;

  const IniatoSeatIndicator({
    super.key,
    required this.availableSeats,
    this.totalSeats = 4,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalSeats.clamp(1, 6);
    final occupied = (safeTotal - availableSeats).clamp(0, safeTotal);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel) ...[
          Text(
            '$availableSeats ${availableSeats == 1 ? 'seat' : 'seats'} left',
            style: IniatoTypography.caption.copyWith(
              color: IniatoColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
        ],
        ...List.generate(safeTotal, (index) {
          final isOccupied = index < occupied;
          return Padding(
            padding: const EdgeInsets.only(left: 2),
            child: Icon(
              isOccupied ? Icons.person_rounded : Icons.person_outline_rounded,
              size: 18,
              color: isOccupied
                  ? IniatoColors.primaryGreen
                  : IniatoColors.brandGreen.withValues(alpha: 0.6),
            ),
          );
        }),
      ],
    );
  }
}

/// Rounded organic bottom sheet wrapper with drag handle.
class IniatoBottomSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const IniatoBottomSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(IniatoRadius.sheet),
        ),
        boxShadow: IniatoShadows.sheet,
      ),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: IniatoColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Bottom navigation bar item model.
class IniatoNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const IniatoNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Concept C bottom navigation bar with mint pill behind active icon.
class IniatoBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final List<IniatoNavItem> items;
  final ValueChanged<int> onTap;

  const IniatoBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border:
            const Border(top: BorderSide(color: IniatoColors.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: IniatoColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = i == currentIndex;
              final item = items[i];
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  splashColor: IniatoColors.softMint,
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? IniatoColors.softMint
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(IniatoRadius.pill),
                        ),
                        child: Icon(
                          selected ? item.activeIcon : item.icon,
                          size: 22,
                          color: selected
                              ? IniatoColors.primaryGreen
                              : IniatoColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: IniatoTypography.fontFamily,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? IniatoColors.primaryGreen
                              : IniatoColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Soft mint location search panel matching Concept-C/02-home.png.
class IniatoLocationInput extends StatelessWidget {
  final String pickupLabel;
  final String destinationHint;
  final VoidCallback onPickupTap;
  final VoidCallback onDestinationTap;
  final VoidCallback onSubmitTap;

  const IniatoLocationInput({
    super.key,
    required this.pickupLabel,
    this.destinationHint = 'Enter destination',
    required this.onPickupTap,
    required this.onDestinationTap,
    required this.onSubmitTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: IniatoColors.lightMint,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
      ),
      child: Row(
        children: [
          const IniatoRouteIndicator(lineHeight: 26, nodeSize: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: onPickupTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            pickupLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: IniatoTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: IniatoColors.textPrimary,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: IniatoColors.border),
                ),
                InkWell(
                  onTap: onDestinationTap,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            destinationHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: IniatoTypography.body.copyWith(
                              color: IniatoColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: onSubmitTap,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: IniatoColors.primaryGreen,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Branded loading indicator with green & orange route-node pulse.
class IniatoLoadingIndicator extends StatefulWidget {
  final String? message;

  const IniatoLoadingIndicator({super.key, this.message});

  @override
  State<IniatoLoadingIndicator> createState() => _IniatoLoadingIndicatorState();
}

class _IniatoLoadingIndicatorState extends State<IniatoLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final scale = 0.9 + (_ctrl.value * 0.2);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: IniatoColors.primaryGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Container(
                  width: 28,
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: IniatoColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Transform.scale(
                  scale: 2.0 - scale,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: const BoxDecoration(
                      color: IniatoColors.brandOrange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (widget.message != null) ...[
          const SizedBox(height: 14),
          Text(
            widget.message!,
            style: IniatoTypography.secondary,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

/// Circular white recenter map control matching Concept-C/02-home.png.
class IniatoMapRecenterButton extends StatelessWidget {
  final VoidCallback onPressed;

  const IniatoMapRecenterButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: IniatoShadows.floating,
          ),
          child: const Icon(
            Icons.my_location_rounded,
            color: IniatoColors.primaryGreen,
            size: 22,
          ),
        ),
      ),
    );
  }
}

/// Pulsing green "You're here" location marker for map overlays / web preview.
class IniatoUserLocationMarker extends StatelessWidget {
  final bool showLabel;

  const IniatoUserLocationMarker({super.key, this.showLabel = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabel) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(IniatoRadius.pill),
              boxShadow: IniatoShadows.floating,
            ),
            child: Text(
              "You're here",
              style: IniatoTypography.caption.copyWith(
                color: IniatoColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: IniatoColors.brandGreen.withValues(alpha: 0.22),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: IniatoColors.primaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Warm, light, desaturated organic map canvas used on Web where Mapbox native is unsupported.
class IniatoOrganicMapFallback extends StatelessWidget {
  final bool showUserMarker;
  final bool showRouteLine;
  final int autoCount;

  const IniatoOrganicMapFallback({
    super.key,
    this.showUserMarker = true,
    this.showRouteLine = false,
    this.autoCount = 3,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return Container(
          color: const Color(0xFFF6F2E9),
          child: Stack(
            children: [
              CustomPaint(
                size: Size(w, h),
                painter: _OrganicMapPainter(showRouteLine: showRouteLine),
              ),
              if (autoCount > 0) ...[
                Positioned(
                  left: w * 0.26,
                  top: h * 0.30,
                  child: const AutoRickshawIllustration(size: 34),
                ),
                if (autoCount > 1)
                  Positioned(
                    right: w * 0.16,
                    top: h * 0.42,
                    child: const AutoRickshawIllustration(
                      size: 34,
                      facingRight: false,
                    ),
                  ),
                if (autoCount > 2)
                  Positioned(
                    left: w * 0.18,
                    bottom: h * 0.26,
                    child: const AutoRickshawIllustration(size: 34),
                  ),
              ],
              if (showUserMarker)
                const Center(child: IniatoUserLocationMarker()),
            ],
          ),
        );
      },
    );
  }
}

class _OrganicMapPainter extends CustomPainter {
  final bool showRouteLine;

  _OrganicMapPainter({required this.showRouteLine});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft green parks
    final parkPaint = Paint()..color = const Color(0xFFDDEFD6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.05, h * 0.14, w * 0.26, h * 0.22),
        const Radius.circular(18),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.40, h * 0.56, w * 0.28, h * 0.24),
        const Radius.circular(24),
      ),
      parkPaint,
    );

    // Light white road grid
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    final minorRoad = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(0, h * 0.35), Offset(w, h * 0.22), roadPaint);
    canvas.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.58), roadPaint);
    canvas.drawLine(Offset(w * 0.32, 0), Offset(w * 0.48, h), roadPaint);
    canvas.drawLine(Offset(w * 0.74, 0), Offset(w * 0.62, h), minorRoad);
    canvas.drawLine(Offset(0, h * 0.52), Offset(w * 0.65, h * 0.48), minorRoad);

    if (showRouteLine) {
      final routePaint = Paint()
        ..color = IniatoColors.brandGreen
        ..strokeWidth = 6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final route = Path()
        ..moveTo(w * 0.28, h * 0.24)
        ..quadraticBezierTo(w * 0.35, h * 0.52, w * 0.52, h * 0.58)
        ..quadraticBezierTo(w * 0.66, h * 0.62, w * 0.76, h * 0.76);
      canvas.drawPath(route, routePaint);

      // Origin green dot
      canvas.drawCircle(
        Offset(w * 0.28, h * 0.24),
        8,
        Paint()..color = IniatoColors.primaryGreen,
      );
      canvas.drawCircle(
        Offset(w * 0.28, h * 0.24),
        4,
        Paint()..color = Colors.white,
      );

      // Destination orange pin
      canvas.drawCircle(
        Offset(w * 0.76, h * 0.76),
        10,
        Paint()..color = IniatoColors.brandOrange,
      );
      canvas.drawCircle(
        Offset(w * 0.76, h * 0.76),
        4,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reusable driver info + vehicle number + call action card.
class IniatoDriverCard extends StatelessWidget {
  final String driverName;
  final String? vehicleNumber;
  final VoidCallback? onCallTap;

  const IniatoDriverCard({
    super.key,
    required this.driverName,
    this.vehicleNumber,
    this.onCallTap,
  });

  @override
  Widget build(BuildContext context) {
    final initials = driverName.isNotEmpty
        ? driverName
            .trim()
            .split(RegExp(r'\s+'))
            .where((e) => e.isNotEmpty)
            .map((e) => e[0])
            .take(2)
            .join()
            .toUpperCase()
        : 'D';

    return Column(
      children: [
        Row(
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
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                driverName,
                style: IniatoTypography.cardHeading,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onCallTap != null)
              InkWell(
                onTap: onCallTap,
                borderRadius: BorderRadius.circular(IniatoRadius.pill),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: IniatoColors.primaryGreen,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.call_outlined,
                    color: IniatoColors.primaryGreen,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
        if (vehicleNumber != null && vehicleNumber!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: IniatoColors.lightMint,
              borderRadius: BorderRadius.circular(IniatoRadius.button),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.electric_rickshaw_outlined,
                  color: IniatoColors.primaryGreen,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  vehicleNumber!,
                  style: IniatoTypography.sectionHeading.copyWith(
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Soft mint fare summary pill/card.
class IniatoFareCard extends StatelessWidget {
  final String label;
  final String amountText;
  final bool isEstimate;

  const IniatoFareCard({
    super.key,
    this.label = 'Your fare',
    required this.amountText,
    this.isEstimate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: IniatoColors.lightMint,
        borderRadius: BorderRadius.circular(IniatoRadius.button),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: IniatoColors.primaryGreen,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: IniatoTypography.body),
                if (isEstimate)
                  Text(
                    'Estimated fare',
                    style: IniatoTypography.caption,
                  ),
              ],
            ),
          ),
          Text(
            amountText,
            style: IniatoTypography.fare,
          ),
        ],
      ),
    );
  }
}
