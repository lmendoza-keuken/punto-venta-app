import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class CertificateTile extends StatelessWidget {
  final PickedLocalFile? file;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final String pickLabel;

  const CertificateTile({
    super.key,
    required this.file,
    required this.enabled,
    required this.onPick,
    required this.onClear,
    this.pickLabel = 'Seleccionar PDF',
  });

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return OutlinedButton.icon(
        onPressed: enabled ? onPick : null,
        icon: const Icon(Icons.attach_file),
        label: Text(pickLabel),
        style: RegistrationStyles.outlineButton.merge(
          OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingM,
              vertical: AppDimensions.paddingM,
            ),
            alignment: Alignment.centerLeft,
          ),
        ),
      );
    }

    final bytes = file!.size;
    final sizeLabel = (bytes != null && bytes > 0)
        ? '${(bytes / 1024).toStringAsFixed(1)} KB'
        : null;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf, color: AppColors.error),
        title: Text(
          file!.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: sizeLabel != null ? Text(sizeLabel) : null,
        trailing: enabled
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: onClear,
                tooltip: 'Quitar',
              )
            : null,
        onTap: enabled ? onPick : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
          side: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
      ),
    );
  }
}
