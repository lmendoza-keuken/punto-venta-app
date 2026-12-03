import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';

class RegistrationFormHeader extends StatelessWidget {
  const RegistrationFormHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Alta de usuario',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimensions.paddingS),
        Text(
          'Solicitá tu alta en PVS con los datos del local',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.35,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Divider(
          height: 1,
          thickness: 1,
          color: AppColors.textHint.withValues(alpha: 0.45),
        ),
      ],
    );
  }
}
