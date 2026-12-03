import 'dart:io';

import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_section_label.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class LocalPhotosStep extends StatelessWidget {
  final List<PickedLocalFile> photos;
  final int maxPhotos;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const LocalPhotosStep({
    super.key,
    required this.photos,
    required this.maxPhotos,
    required this.enabled,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RegistrationSectionLabel(
          title: 'Fotos del local',
          subtitle: 'Máximo $maxPhotos (${photos.length}/$maxPhotos)',
        ),
        const SizedBox(height: AppDimensions.paddingS),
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
  final PickedLocalFile file;
  final bool enabled;
  final VoidCallback onRemove;

  const _PhotoThumb({
    required this.file,
    required this.enabled,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final path = file.path;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
          child: SizedBox(
            width: 88,
            height: 88,
            child: path != null && path.isNotEmpty
                ? Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallback(),
                  )
                : _fallback(),
          ),
        ),
        if (enabled)
          Positioned(
            top: -8,
            right: -8,
            child: Material(
              color: AppColors.error,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fallback() {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Text(
          file.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _AddPhotoButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 88,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: RegistrationStyles.outlineButton.copyWith(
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
