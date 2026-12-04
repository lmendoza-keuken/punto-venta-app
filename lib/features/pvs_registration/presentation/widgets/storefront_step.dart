import 'dart:io';

import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class StorefrontStep extends StatelessWidget {
  const StorefrontStep({
    super.key,
    required this.photos,
    required this.maxPhotos,
    required this.enabled,
    required this.onAdd,
    required this.onRemove,
  });

  final List<PickedLocalFile> photos;
  final int maxPhotos;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Agregá entre 1 y $maxPhotos fotos del frente del local. '
          'Desde galería podés seleccionar varias a la vez.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Wrap(
          spacing: AppDimensions.paddingS,
          runSpacing: AppDimensions.paddingS,
          children: [
            for (var i = 0; i < photos.length; i++)
              _PhotoThumb(
                file: photos[i],
                enabled: enabled,
                onRemove: () => onRemove(i),
              ),
            if (photos.length < maxPhotos)
              _AddPhotoButton(enabled: enabled, onTap: onAdd),
          ],
        ),
      ],
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({
    required this.file,
    required this.enabled,
    required this.onRemove,
  });

  final PickedLocalFile file;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
          child: SizedBox(
            width: 96,
            height: 96,
            child: file.path != null
                ? Image.file(
                    File(file.path!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.background,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image),
                    ),
                  )
                : Container(
                    color: AppColors.background,
                    alignment: Alignment.center,
                    child: const Icon(Icons.image),
                  ),
          ),
        ),
        if (enabled)
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.close, size: 16),
              onPressed: onRemove,
            ),
          ),
      ],
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: RegistrationStyles.outlineButton.copyWith(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
            ),
          ),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined),
            SizedBox(height: 4),
            Text('Agregar', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
