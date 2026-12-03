import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/core/utils/validators.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/certificate_with_number_fields.dart';

class CertificatesStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController ingresosBrutosController;
  final TextEditingController cuitController;
  final PickedLocalFile? ingresosBrutosCertificate;
  final PickedLocalFile? cuitCertificate;
  final bool enabled;
  final VoidCallback onPickIngresosBrutos;
  final VoidCallback onClearIngresosBrutos;
  final VoidCallback onPickCuit;
  final VoidCallback onClearCuit;
  final VoidCallback onSubmit;

  const CertificatesStep({
    super.key,
    required this.formKey,
    required this.ingresosBrutosController,
    required this.cuitController,
    required this.ingresosBrutosCertificate,
    required this.cuitCertificate,
    required this.enabled,
    required this.onPickIngresosBrutos,
    required this.onClearIngresosBrutos,
    required this.onPickCuit,
    required this.onClearCuit,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CertificateWithNumberFields(
            numberController: ingresosBrutosController,
            numberLabel: 'Número de ingresos brutos',
            numberEmptyMessage: 'Ingresá el número de ingresos brutos',
            certificateTitle: 'Certificado de ingresos brutos',
            certificateSubtitle: 'PDF del certificado',
            certificate: ingresosBrutosCertificate,
            enabled: enabled,
            onPick: onPickIngresosBrutos,
            onClear: onClearIngresosBrutos,
          ),
          const SizedBox(height: AppDimensions.paddingXL),
          CertificateWithNumberFields(
            numberController: cuitController,
            numberLabel: 'Número de CUIT',
            numberHint: 'XX-XXXXXXXX-X',
            numberEmptyMessage: 'Ingresá el número de CUIT',
            numberValidator: Validators.validateCuit,
            certificateTitle: 'Certificado CUIT',
            certificateSubtitle: 'PDF del certificado',
            certificate: cuitCertificate,
            enabled: enabled,
            onPick: onPickCuit,
            onClear: onClearCuit,
            onNumberSubmitted: onSubmit,
          ),
        ],
      ),
    );
  }
}
