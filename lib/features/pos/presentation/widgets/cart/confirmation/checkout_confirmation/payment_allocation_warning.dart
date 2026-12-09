import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';

class PaymentAllocationWarning extends StatelessWidget {
  final double totalAmount;
  final double totalAllocated;

  /// Monto de "Paga con" del efectivo (si hay). Si el excedente de bases
  /// no supera este valor, se muestra como Cambio en lugar de error.
  final double? cashReceivedAmount;

  const PaymentAllocationWarning({
    super.key,
    required this.totalAmount,
    required this.totalAllocated,
    this.cashReceivedAmount,
  });

  @override
  Widget build(BuildContext context) {
    final shortfall = double.parse(
      (totalAmount - totalAllocated).toStringAsFixed(2),
    );
    final excess = double.parse(
      (totalAllocated - totalAmount).toStringAsFixed(2),
    );
    final isShort = shortfall > 0.009;
    final cashReceived = cashReceivedAmount ?? 0.0;
    final excessIsChange = !isShort &&
        excess > 0.009 &&
        cashReceived > 0.009 &&
        excess <= cashReceived + 0.009;

    if (excessIsChange) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.payments_outlined,
                color: AppColors.success, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Cambio: ${excess.formatToCurrency()}',
                style: const TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isShort
                  ? 'Falta asignar: ${shortfall.formatToCurrency()}'
                  : 'El monto asignado supera el total por ${excess.formatToCurrency()}',
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
