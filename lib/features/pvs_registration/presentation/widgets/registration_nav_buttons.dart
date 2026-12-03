import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class RegistrationNavButtons extends StatelessWidget {
  final bool showBack;
  final bool isLastStep;
  final bool submitting;
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  const RegistrationNavButtons({
    super.key,
    required this.showBack,
    required this.isLastStep,
    required this.submitting,
    this.onBack,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack) ...[
          Expanded(
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: submitting ? null : onBack,
                style: RegistrationStyles.outlineButton,
                child: const Text(
                  'Atrás',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.paddingM),
        ],
        Expanded(
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: submitting ? null : onNext,
              child: submitting
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      isLastStep ? 'Guardar' : 'Siguiente',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
