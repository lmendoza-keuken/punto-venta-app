import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';

Future<void> showSubmissionSentDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline,
          color: AppColors.success,
          size: 48,
        ),
        title: const Text('Solicitud enviada'),
        content: const Text(
          'Ya se envió su solicitud a PVS para el alta de su usuario.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Aceptar'),
          ),
        ],
      );
    },
  );
}
