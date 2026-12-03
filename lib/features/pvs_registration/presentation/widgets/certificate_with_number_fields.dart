import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/certificate_tile.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_section_label.dart';

class CertificateWithNumberFields extends StatelessWidget {
  final TextEditingController numberController;
  final String numberLabel;
  final String? numberHint;
  final String numberEmptyMessage;
  final FormFieldValidator<String>? numberValidator;
  final String certificateTitle;
  final String certificateSubtitle;
  final PickedLocalFile? certificate;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final VoidCallback? onNumberSubmitted;

  const CertificateWithNumberFields({
    super.key,
    required this.numberController,
    required this.numberLabel,
    this.numberHint,
    required this.numberEmptyMessage,
    this.numberValidator,
    required this.certificateTitle,
    required this.certificateSubtitle,
    required this.certificate,
    required this.enabled,
    required this.onPick,
    required this.onClear,
    this.onNumberSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegistrationSectionLabel(
          title: certificateTitle,
          subtitle: certificateSubtitle,
        ),
        const SizedBox(height: AppDimensions.paddingL),
        TextFormField(
          controller: numberController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: onNumberSubmitted != null
              ? TextInputAction.done
              : TextInputAction.next,
          onFieldSubmitted:
              onNumberSubmitted != null ? (_) => onNumberSubmitted!() : null,
          decoration: InputDecoration(
            labelText: numberLabel,
            hintText: numberHint,
            prefixIcon: const Icon(Icons.badge_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
            ),
          ),
          validator: numberValidator ??
              (value) {
                final raw = value?.trim() ?? '';
                if (raw.isEmpty) return numberEmptyMessage;
                return null;
              },
        ),
        
        const SizedBox(height: AppDimensions.paddingS),
        CertificateTile(
          file: certificate,
          enabled: enabled,
          onPick: onPick,
          onClear: onClear,
        ),
      ],
    );
  }
}
