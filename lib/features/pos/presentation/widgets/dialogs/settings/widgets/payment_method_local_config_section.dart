import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';

class PaymentMethodLocalConfigSection extends StatelessWidget {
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
    if (discount == null || discount == 0) return 'Sin ajuste';
    if (discount > 0) {
      return 'Desc. ${discount.toStringAsFixed(discount.truncateToDouble() == discount ? 0 : 2)}%';
    }
    return 'Recargo ${discount.abs().toStringAsFixed(discount.abs().truncateToDouble() == discount.abs() ? 0 : 2)}%';
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.percent,
      title: 'Descuento / recargo',
      subtitle: 'Se guarda al confirmar el diálogo',
      children: [
        Text(
          'Elegí si el medio descuenta o recarga, y el porcentaje.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        PaymentAdjustmentPercentField(
          controller: discountController,
          kind: adjustmentKind,
          onKindChanged: onAdjustmentKindChanged,
          enabled: enabled,
          percentLabel: 'Porcentaje',
        ),
      ],
    );
  }
}
