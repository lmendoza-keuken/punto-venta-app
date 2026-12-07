import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/certificate_tile.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_section_label.dart';

class DocumentsStep extends StatelessWidget {
  const DocumentsStep({
    super.key,
    required this.formKey,
    required this.accountType,
    required this.enabled,
    required this.validating,
    required this.cuitNumberController,
    required this.iibbNumberController,
    required this.cuitCertificate,
    required this.iibbCertificate,
    required this.estatuto,
    required this.actaDirectorio,
    required this.poderes,
    required this.designacionCargos,
    required this.onPickCuit,
    required this.onClearCuit,
    required this.onPickIibb,
    required this.onClearIibb,
    required this.onPickEstatuto,
    required this.onClearEstatuto,
    required this.onPickActa,
    required this.onClearActa,
    required this.onPickPoderes,
    required this.onClearPoderes,
    required this.onPickDesignacion,
    required this.onClearDesignacion,
  });

  final GlobalKey<FormState> formKey;
  final PvsAccountType accountType;
  final bool enabled;
  final bool validating;
  final TextEditingController cuitNumberController;
  final TextEditingController iibbNumberController;
  final PickedLocalFile? cuitCertificate;
  final PickedLocalFile? iibbCertificate;
  final PickedLocalFile? estatuto;
  final PickedLocalFile? actaDirectorio;
  final PickedLocalFile? poderes;
  final PickedLocalFile? designacionCargos;
  final VoidCallback onPickCuit;
  final VoidCallback onClearCuit;
  final VoidCallback onPickIibb;
  final VoidCallback onClearIibb;
  final VoidCallback onPickEstatuto;
  final VoidCallback onClearEstatuto;
  final VoidCallback onPickActa;
  final VoidCallback onClearActa;
  final VoidCallback onPickPoderes;
  final VoidCallback onClearPoderes;
  final VoidCallback onPickDesignacion;
  final VoidCallback onClearDesignacion;

  @override
  Widget build(BuildContext context) {
    if (validating) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppDimensions.paddingXL),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: AppDimensions.paddingM),
            Text('Validando fecha de emisión...'),
          ],
        ),
      );
    }

    switch (accountType) {
      case PvsAccountType.monotributista:
        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RegistrationSectionLabel(
                title: 'Constancia de CUIT',
                subtitle: 'Actualizada (menos de 3 meses)',
              ),
              const SizedBox(height: AppDimensions.paddingS),
              TextFormField(
                controller: cuitNumberController,
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9\-]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Número de CUIT',
                  hintText: 'Sin espacios',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.isEmpty) return 'Requerido';
                  if (digits.length != 11) {
                    return 'El CUIT debe tener 11 dígitos';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.paddingM),
              CertificateTile(
                file: cuitCertificate,
                enabled: enabled,
                onPick: onPickCuit,
                onClear: onClearCuit,
                pickLabel: 'Seleccionar PDF o imagen',
              ),
            ],
          ),
        );
      case PvsAccountType.responsableInscripto:
        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const RegistrationSectionLabel(
                title: 'Constancia de Ingresos Brutos',
                subtitle: 'Actualizada (menos de 3 meses)',
              ),
              const SizedBox(height: AppDimensions.paddingS),
              TextFormField(
                controller: iibbNumberController,
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9\-/]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Número de Ingresos Brutos',
                  hintText: 'Tal como figura en la constancia',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Requerido';
                  final digits = value.replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 8) {
                    return 'Ingresá un número válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppDimensions.paddingM),
              CertificateTile(
                file: iibbCertificate,
                enabled: enabled,
                onPick: onPickIibb,
                onClear: onClearIibb,
                pickLabel: 'Seleccionar PDF o imagen',
              ),
            ],
          ),
        );
      case PvsAccountType.sociedades:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RegistrationSectionLabel(
              title: 'Estatuto',
              subtitle: 'Copia completa del estatuto social',
            ),
            CertificateTile(
              file: estatuto,
              enabled: enabled,
              onPick: onPickEstatuto,
              onClear: onClearEstatuto,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            const RegistrationSectionLabel(
              title: 'Acta de directorio',
              subtitle: 'Última acta de directorio',
            ),
            CertificateTile(
              file: actaDirectorio,
              enabled: enabled,
              onPick: onPickActa,
              onClear: onClearActa,
            ),
            const SizedBox(height: AppDimensions.paddingM),
            const RegistrationSectionLabel(
              title: 'Poderes (si los hay)',
              subtitle: 'Copia de los poderes vigentes',
            ),
            CertificateTile(
              file: poderes,
              enabled: enabled,
              onPick: onPickPoderes,
              onClear: onClearPoderes,
              pickLabel: 'Seleccionar PDF (opcional)',
            ),
            const SizedBox(height: AppDimensions.paddingM),
            const RegistrationSectionLabel(
              title: 'Designación de cargos',
              subtitle: 'Constancia de autoridades vigente',
            ),
            CertificateTile(
              file: designacionCargos,
              enabled: enabled,
              onPick: onPickDesignacion,
              onClear: onClearDesignacion,
            ),
          ],
        );
    }
  }
}
