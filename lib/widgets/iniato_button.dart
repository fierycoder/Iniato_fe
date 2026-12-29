import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/design_system.dart';

/// Reusable Iniato-branded primary/outlined/soft button (Concept C).
class IniatoButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool outlined;
  final bool soft;
  final double? width;
  final double height;
  final Color? color;

  const IniatoButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.trailingIcon,
    this.outlined = false,
    this.soft = false,
    this.width,
    this.height = 54,
    this.color,
  });

  @override
  State<IniatoButton> createState() => _IniatoButtonState();
}

class _IniatoButtonState extends State<IniatoButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scaleAnim = Tween(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed == null || widget.isLoading) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _controller.forward();
    }
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails _) {
    _controller.reverse();
    if (!widget.isLoading) widget.onPressed?.call();
  }

  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null || widget.isLoading;
    final bg = widget.color ?? IniatoColors.primaryGreen;

    if (widget.outlined) {
      return GestureDetector(
        onTapDown: disabled ? null : _onTapDown,
        onTapUp: disabled ? null : _onTapUp,
        onTapCancel: _onTapCancel,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: AnimatedOpacity(
            opacity: disabled && !widget.isLoading ? 0.5 : 1.0,
            duration: const Duration(milliseconds: 180),
            child: Container(
              width: widget.width ?? double.infinity,
              constraints: BoxConstraints(minHeight: widget.height),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(IniatoRadius.button),
                border: Border.all(color: bg, width: 1.5),
              ),
              child: _buildContent(bg),
            ),
          ),
        ),
      );
    }

    if (widget.soft) {
      return GestureDetector(
        onTapDown: disabled ? null : _onTapDown,
        onTapUp: disabled ? null : _onTapUp,
        onTapCancel: _onTapCancel,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Container(
            width: widget.width ?? double.infinity,
            constraints: BoxConstraints(minHeight: widget.height),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: IniatoColors.softMint,
              borderRadius: BorderRadius.circular(IniatoRadius.button),
            ),
            child: _buildContent(bg),
          ),
        ),
      );
    }

    return GestureDetector(
      onTapDown: disabled ? null : _onTapDown,
      onTapUp: disabled ? null : _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: AnimatedOpacity(
          opacity: disabled && !widget.isLoading ? 0.5 : 1.0,
          duration: const Duration(milliseconds: 180),
          child: Container(
            width: widget.width ?? double.infinity,
            constraints: BoxConstraints(minHeight: widget.height),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(IniatoRadius.button),
              boxShadow: disabled
                  ? const []
                  : [
                      BoxShadow(
                        color: bg.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: _buildContent(Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Color fg) {
    if (widget.isLoading) {
      return Center(
        child: SizedBox(
          height: 22,
          width: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: fg,
          ),
        ),
      );
    }

    if (widget.trailingIcon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 20, color: fg),
            const SizedBox(width: 8),
          ],
          const Spacer(),
          Text(
            widget.label,
            style: IniatoTypography.button.copyWith(color: fg),
          ),
          const Spacer(),
          Icon(widget.trailingIcon, size: 22, color: fg),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            style: IniatoTypography.button.copyWith(color: fg),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
