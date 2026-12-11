import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';

/// Chip visible con % y monto de descuento/recargo del método de pago.
class PaymentMethodAdjustmentBadge extends StatelessWidget {
  final PaymentMethod paymentMethod;

  const PaymentMethodAdjustmentBadge({
    super.key,
    required this.paymentMethod,
  });

  @override
  Widget build(BuildContext context) {
    final discountPct = paymentMethod.effectiveDiscount();
    if (discountPct == null || discountPct == 0) {
      return const SizedBox.shrink();
    }

    final baseAmount = paymentMethod.amount ?? 0.0;
    final hasAmount = baseAmount > 0;
    final isDiscount = discountPct > 0;
    final color = isDiscount ? AppColors.success : AppColors.warning;
    final pctLabel = isDiscount
        ? '-${discountPct.toStringAsFixed(2)}%'
        : '+${(-discountPct).toStringAsFixed(2)}%';
    final title = isDiscount ? 'Descuento' : 'Recargo';

    // Sin amount asignado: solo mostrar el % (evita montos inventados).
    if (!hasAmount) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$title $pctLabel',
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final adjustedAmount = ApplyPaymentMethodDiscountUseCase.applyToAmount(
      baseAmount,
      discountPct,
    );
    final delta = ApplyPaymentMethodDiscountUseCase.round2(
      adjustedAmount - baseAmount,
    );
    final moneyLabel = isDiscount
        ? '-${(-delta).formatToCurrency()}'
        : '+${delta.formatToCurrency()}';

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                '$title $pctLabel  ·  $moneyLabel',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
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
