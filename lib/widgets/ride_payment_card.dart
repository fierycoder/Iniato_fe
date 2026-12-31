import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config/design_system.dart';

/// Format rupees cleanly: ₹80 for whole numbers, ₹80.50 when paise exist.
String formatInr(double amount) {
  final rounded = (amount * 100).round() / 100;
  return rounded == rounded.roundToDouble()
      ? '₹${rounded.toStringAsFixed(0)}'
      : '₹${rounded.toStringAsFixed(2)}';
}

/// Build an NPCI-compliant UPI payment URI scannable by GPay, PhonePe, Paytm, BHIM.
String buildUpiUri({
  required String upiId,
  required String payeeName,
  required double amount,
  required String note,
}) {
  return 'upi://pay'
      '?pa=${Uri.encodeQueryComponent(upiId.trim())}'
      '&pn=${Uri.encodeQueryComponent(payeeName.trim().isEmpty ? 'Iniato Driver' : payeeName.trim())}'
      '&am=${amount.toStringAsFixed(2)}'
      '&cu=INR'
      '&tn=${Uri.encodeQueryComponent(note)}';
}

/// Post-ride payment card offering a scannable UPI QR code OR Cash payment.
class RidePaymentCard extends StatefulWidget {
  final double amount;
  final double? convenienceFee;
  final String? driverName;
  final String? driverUpiId;
  final String note;
  final ValueChanged<String>? onMethodChanged;

  const RidePaymentCard({
    super.key,
    required this.amount,
    this.convenienceFee,
    this.driverName,
    this.driverUpiId,
    required this.note,
    this.onMethodChanged,
  });

  @override
  State<RidePaymentCard> createState() => _RidePaymentCardState();
}

class _RidePaymentCardState extends State<RidePaymentCard> {
  late bool _isUpi;
  bool _markedPaid = false;

  bool get _hasUpi =>
      widget.driverUpiId != null && widget.driverUpiId!.trim().contains('@');

  @override
  void initState() {
    super.initState();
    _isUpi = _hasUpi;
  }

  void _selectMode(bool upi) {
    setState(() {
      _isUpi = upi;
      _markedPaid = false;
    });
    widget.onMethodChanged?.call(upi ? 'UPI' : 'CASH');
  }

  @override
  Widget build(BuildContext context) {
    final fee = widget.convenienceFee ?? 0.0;
    final upiUri = _hasUpi
        ? buildUpiUri(
            upiId: widget.driverUpiId!,
            payeeName: widget.driverName ?? 'Iniato Driver',
            amount: widget.amount,
            note: widget.note,
          )
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(IniatoRadius.card),
        border: Border.all(color: IniatoColors.border),
        boxShadow: IniatoShadows.card,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pay driver',
                style: IniatoTypography.sectionHeading,
              ),
              Text(
                formatInr(widget.amount),
                style: IniatoTypography.fare.copyWith(fontSize: 24),
              ),
            ],
          ),
          if (fee > 0) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Includes ${formatInr(fee)} platform fee (no extra charge)',
                style: IniatoTypography.caption.copyWith(
                  color: IniatoColors.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Toggle between UPI Scanner and Cash
          Row(
            children: [
              Expanded(
                child: _PaymentToggle(
                  label: 'UPI / Scan QR',
                  icon: Icons.qr_code_2_rounded,
                  selected: _isUpi,
                  onTap: () => _selectMode(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PaymentToggle(
                  label: 'Cash',
                  icon: Icons.payments_outlined,
                  selected: !_isUpi,
                  onTap: () => _selectMode(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isUpi) ...[
            if (_hasUpi && upiUri != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(IniatoRadius.button),
                  border: Border.all(color: IniatoColors.border, width: 1.5),
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: upiUri,
                      version: QrVersions.auto,
                      size: 185,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            widget.driverUpiId!,
                            style: IniatoTypography.body.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: widget.driverUpiId!),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('UPI ID copied')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          color: IniatoColors.primaryGreen,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Scan with GPay, PhonePe, Paytm or BHIM',
                      style: IniatoTypography.caption.copyWith(
                        color: IniatoColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(IniatoRadius.sm),
                onTap: () => setState(() => _markedPaid = !_markedPaid),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: _markedPaid
                        ? IniatoColors.softMint
                        : IniatoColors.lightMint,
                    borderRadius: BorderRadius.circular(IniatoRadius.sm),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _markedPaid
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color: IniatoColors.primaryGreen,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _markedPaid
                            ? 'Marked paid via UPI'
                            : "I've paid via UPI",
                        style: IniatoTypography.body.copyWith(
                          color: IniatoColors.primaryGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: IniatoColors.softOrange,
                  borderRadius: BorderRadius.circular(IniatoRadius.sm),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: IniatoColors.brandOrange,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Driver hasn't added a UPI ID yet. You can scan the driver's own QR or pay in cash.",
                        style: IniatoTypography.caption.copyWith(
                          color: const Color(0xFFB4690E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: IniatoColors.lightMint,
                borderRadius: BorderRadius.circular(IniatoRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.payments_rounded,
                    color: IniatoColors.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Please hand ${formatInr(widget.amount)} directly to your driver in cash.',
                      style: IniatoTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentToggle extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentToggle({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? IniatoColors.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(IniatoRadius.button),
          border: Border.all(
            color: selected ? IniatoColors.primaryGreen : IniatoColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : IniatoColors.textPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: IniatoTypography.caption.copyWith(
                  color: selected ? Colors.white : IniatoColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
