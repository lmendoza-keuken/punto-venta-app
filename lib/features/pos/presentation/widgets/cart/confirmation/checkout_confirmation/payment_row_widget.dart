import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_method_adjustment_badge.dart';

class PaymentRowWidget extends StatelessWidget {
  final PaymentMethod paymentMethod;
  final TextEditingController amountController;
  final FocusNode? amountFocusNode;
  final IconData icon;
  final bool showDeleteButton;
  final VoidCallback? onDelete;
  final VoidCallback? onChangeMethod;
  final ValueChanged<String> onCollectedChanged;
  final Widget? detailsWidget;

  const PaymentRowWidget({
    super.key,
    required this.paymentMethod,
    required this.amountController,
    this.amountFocusNode,
    required this.icon,
    required this.showDeleteButton,
    this.onDelete,
    this.onChangeMethod,
    required this.onCollectedChanged,
    this.detailsWidget,
  });

  @override
  Widget build(BuildContext context) {
    final isCash = paymentMethod.description.toLowerCase().contains('efectivo') ||
        paymentMethod.shortDescription.toLowerCase().contains('efectivo');
    final baseAmount = paymentMethod.amount ?? 0.0;
    final adjustedAmount = ApplyPaymentMethodDiscountUseCase.applyToAmount(
      baseAmount,
      paymentMethod.effectiveDiscount(),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.success, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        paymentMethod.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        paymentMethod.shortDescription,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (onChangeMethod != null)
                  TextButton(
                    onPressed: onChangeMethod,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child:
                        const Text('Cambiar', style: TextStyle(fontSize: 13)),
                  ),
                if (showDeleteButton)
                  IconButton(
                    icon: const Icon(Icons.delete, color: AppColors.error),
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
            PaymentMethodAdjustmentBadge(paymentMethod: paymentMethod),
            const SizedBox(height: 12),
            TextFormField(
              controller: amountController,
              focusNode: amountFocusNode,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [CurrencyInputFormatter()],
              decoration: InputDecoration(
                labelText: isCash ? 'Paga con (Recibido)' : 'Monto a cobrar',
                prefixText: '\$ ',
                border: const OutlineInputBorder(),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                helperText: isCash
                    ? 'A pagar ${adjustedAmount.formatToCurrency()} '
                        '(porción venta ${baseAmount.formatToCurrency()}). '
                        'Si recibe de más → vuelto'
                    : 'Porción venta ${baseAmount.formatToCurrency()} '
                        'con % del medio',
              ),
              onChanged: onCollectedChanged,
            ),
            if (detailsWidget != null) detailsWidget!,
          ],
        ),
      ),
    );
  }
}
