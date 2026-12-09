import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/add_payment_method_button.dart';

class MultiplePaymentsSection extends StatelessWidget {
  final List<Widget> paymentRows;
  final VoidCallback onAddMethodPressed;

  const MultiplePaymentsSection({
    super.key,
    required this.paymentRows,
    required this.onAddMethodPressed,
  });

  /// Ancho mínimo del panel de confirmación para 2 cards por fila.
  static const double _twoColumnMinWidth = 420;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCols = constraints.maxWidth >= _twoColumnMinWidth &&
            paymentRows.length > 1;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (twoCols)
              ..._buildTwoColumnRows()
            else
              ...paymentRows,
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: AddPaymentMethodButton(
                onPressed: onAddMethodPressed,
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _buildTwoColumnRows() {
    final rows = <Widget>[];
    for (var i = 0; i < paymentRows.length; i += 2) {
      final left = paymentRows[i];
      final hasRight = i + 1 < paymentRows.length;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: left),
                const SizedBox(width: 12),
                Expanded(
                  child: hasRight
                      ? paymentRows[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return rows;
  }
}
