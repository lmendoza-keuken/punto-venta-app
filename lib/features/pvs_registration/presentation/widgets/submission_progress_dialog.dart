import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';

/// Dialog no cancelable con % de subida del alta PVS.
class SubmissionProgressDialog extends StatelessWidget {
  const SubmissionProgressDialog({
    super.key,
    required this.progress,
  });

  /// 0.0 .. 1.0
  final double progress;

  @override
  Widget build(BuildContext context) {
    final pct = (progress.clamp(0.0, 1.0) * 100).round();
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Enviando solicitud'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Subiendo documentación… $pct%',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              borderRadius: BorderRadius.circular(AppDimensions.borderRadiusS),
              backgroundColor: AppColors.categoryInactive,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
