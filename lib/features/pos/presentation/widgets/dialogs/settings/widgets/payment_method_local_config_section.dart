import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';

class PaymentMethodLocalConfigSection extends StatefulWidget {
  const PaymentMethodLocalConfigSection({
    super.key,
    required this.discountController,
    required this.adjustmentKind,
    required this.onAdjustmentKindChanged,
    required this.enabled,
  });

  final TextEditingController discountController;
  final PaymentAdjustmentKind adjustmentKind;
  final ValueChanged<PaymentAdjustmentKind> onAdjustmentKindChanged;
  final bool enabled;

  static String summary(double? discount) {
    if (discount == null || discount == 0) return 'Configurar';
    final abs = discount.abs();
    final formatted = abs.toStringAsFixed(
      abs.truncateToDouble() == abs ? 0 : 2,
    );
    if (discount > 0) return 'Descuento $formatted%';
    return 'Recargo $formatted%';
  }

  @override
  State<PaymentMethodLocalConfigSection> createState() =>
      _PaymentMethodLocalConfigSectionState();
}

class _PaymentMethodLocalConfigSectionState
    extends State<PaymentMethodLocalConfigSection> {
  late PaymentAdjustmentKind _kind;

  @override
  void initState() {
    super.initState();
    _kind = widget.adjustmentKind;
    widget.discountController.addListener(_onPercentChanged);
  }

  @override
  void didUpdateWidget(covariant PaymentMethodLocalConfigSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.discountController != widget.discountController) {
      oldWidget.discountController.removeListener(_onPercentChanged);
      widget.discountController.addListener(_onPercentChanged);
    }
    if (oldWidget.adjustmentKind != widget.adjustmentKind &&
        _kind != widget.adjustmentKind) {
      _kind = widget.adjustmentKind;
    }
  }

  @override
  void dispose() {
    widget.discountController.removeListener(_onPercentChanged);
    super.dispose();
  }

  void _onPercentChanged() {
    if (mounted) setState(() {});
  }

  double? get _signedPercent {
    final parsed = parseAbsolutePercent(widget.discountController.text);
    if (parsed == null) return null;
    return _kind.applyTo(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.percent,
      title: 'Descuento / recargo',
      subtitle: PaymentMethodLocalConfigSection.summary(_signedPercent),
      enabled: widget.enabled,
      children: [
        Text(
          'Elegí si el medio descuenta o recarga, y el porcentaje.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        PaymentAdjustmentPercentField(
          controller: widget.discountController,
          kind: _kind,
          onKindChanged: (kind) {
            setState(() => _kind = kind);
            widget.onAdjustmentKindChanged(kind);
          },
          enabled: widget.enabled,
          percentLabel: 'Porcentaje',
        ),
      ],
    );
  }
}
