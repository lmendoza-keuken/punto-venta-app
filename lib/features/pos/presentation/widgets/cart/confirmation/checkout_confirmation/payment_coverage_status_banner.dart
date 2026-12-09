import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';

/// Banner de cobertura (Falta / Monto exacto), igual al de efectivo.
class PaymentCoverageStatusBanner extends StatelessWidget {
  final double expectedAmount;
  final double enteredAmount;

  const PaymentCoverageStatusBanner({
    super.key,
    required this.expectedAmount,
    required this.enteredAmount,
  });

  @override
  Widget build(BuildContext context) {
    final expected = double.parse(expectedAmount.toStringAsFixed(2));
    final entered = double.parse(enteredAmount.toStringAsFixed(2));
    if (entered <= 0.009) return const SizedBox.shrink();

    if (entered < expected - 0.009) {
      final missing = expected - entered;
      return _banner(
        context: context,
        color: AppColors.warning,
        icon: Icons.warning,
        label: 'Falta: ${missing.formatToCurrency()}',
      );
    }

    if ((entered - expected).abs() <= 0.009) {
      return _banner(
        context: context,
        color: AppColors.success,
        icon: Icons.check_circle_outline,
        label: 'Monto exacto',
      );
    }

    return const SizedBox.shrink();
  }

  Widget _banner({
    required BuildContext context,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
