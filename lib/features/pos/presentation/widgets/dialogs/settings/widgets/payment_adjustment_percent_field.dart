import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';

enum PaymentAdjustmentKind { discount, surcharge }

extension PaymentAdjustmentKindX on PaymentAdjustmentKind {
  static PaymentAdjustmentKind fromSigned(double value) {
    return value < 0
        ? PaymentAdjustmentKind.surcharge
        : PaymentAdjustmentKind.discount;
  }

  double applyTo(double absolute) {
    final abs = absolute.abs();
    if (abs == 0) return 0;
    return this == PaymentAdjustmentKind.surcharge ? -abs : abs;
  }
}

String formatAbsolutePercent(double signed) {
  final abs = signed.abs();
  if (abs == abs.truncateToDouble()) return abs.toInt().toString();
  return abs.toString();
}

double? parseAbsolutePercent(String raw) {
  final normalized = raw.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return 0;
  final parsed = double.tryParse(normalized);
  if (parsed == null) return null;
  return parsed.abs();
}

class PaymentAdjustmentPercentField extends StatefulWidget {
  const PaymentAdjustmentPercentField({
    super.key,
    required this.controller,
    required this.kind,
    required this.onKindChanged,
    this.enabled = true,
    this.percentLabel = '%',
  });

  final TextEditingController controller;
  final PaymentAdjustmentKind kind;
  final ValueChanged<PaymentAdjustmentKind> onKindChanged;
  final bool enabled;
  final String percentLabel;

  @override
  State<PaymentAdjustmentPercentField> createState() =>
      _PaymentAdjustmentPercentFieldState();
}

class _PaymentAdjustmentPercentFieldState
    extends State<PaymentAdjustmentPercentField> {
  late PaymentAdjustmentKind _kind;

  @override
  void initState() {
    super.initState();
    _kind = widget.kind;
  }

  @override
  void didUpdateWidget(covariant PaymentAdjustmentPercentField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind && _kind != widget.kind) {
      _kind = widget.kind;
    }
  }

  void _select(PaymentAdjustmentKind kind) {
    if (!widget.enabled || _kind == kind) return;
    setState(() => _kind = kind);
    widget.onKindChanged(kind);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _AdjustmentKindButton(
                label: 'Descuento',
                icon: Icons.south,
                selected: _kind == PaymentAdjustmentKind.discount,
                enabled: widget.enabled,
                onTap: () => _select(PaymentAdjustmentKind.discount),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _AdjustmentKindButton(
                label: 'Recargo',
                icon: Icons.north,
                selected: _kind == PaymentAdjustmentKind.surcharge,
                enabled: widget.enabled,
                onTap: () => _select(PaymentAdjustmentKind.surcharge),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(
            labelText: widget.percentLabel,
            suffixText: '%',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class _AdjustmentKindButton extends StatelessWidget {
  const _AdjustmentKindButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = enabled ? AppColors.primary : Colors.grey.shade500;
    final background = selected ? accent : Colors.grey.shade100;
    final foreground = selected ? Colors.white : Colors.grey.shade800;
    final border = selected ? accent : Colors.grey.shade300;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: enabled ? foreground : Colors.grey.shade500,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: enabled ? foreground : Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
