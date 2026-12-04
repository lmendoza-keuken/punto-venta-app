import 'dart:io';

import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/models/picked_local_file.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class IdentityStep extends StatelessWidget {
  const IdentityStep({
    super.key,
    required this.isSociety,
    required this.dniFront,
    required this.dniBack,
    required this.members,
    required this.enabled,
    required this.validating,
    required this.onPickDniFront,
    required this.onPickDniBack,
    required this.onClearDniFront,
    required this.onClearDniBack,
    required this.onAddMember,
    required this.onRemoveMember,
    required this.onPickMemberFront,
    required this.onPickMemberBack,
  });

  final bool isSociety;
  final PickedLocalFile? dniFront;
  final PickedLocalFile? dniBack;
  final List<MemberDniPick> members;
  final bool enabled;
  final bool validating;
  final VoidCallback onPickDniFront;
  final VoidCallback onPickDniBack;
  final VoidCallback onClearDniFront;
  final VoidCallback onClearDniBack;
  final VoidCallback onAddMember;
  final ValueChanged<int> onRemoveMember;
  final ValueChanged<int> onPickMemberFront;
  final ValueChanged<int> onPickMemberBack;

  @override
  Widget build(BuildContext context) {
    if (validating) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppDimensions.paddingXL),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: AppDimensions.paddingM),
            Text('Validando DNI con OCR...'),
          ],
        ),
      );
    }

    if (!isSociety) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Fotos del DNI (ambos lados)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppDimensions.paddingS),
          _DniSideTile(
            label: 'Frente',
            file: dniFront,
            enabled: enabled,
            onPick: onPickDniFront,
            onClear: onClearDniFront,
          ),
          const SizedBox(height: AppDimensions.paddingS),
          _DniSideTile(
            label: 'Dorso',
            file: dniBack,
            enabled: enabled,
            onPick: onPickDniBack,
            onClear: onClearDniBack,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'DNI de todos los miembros del estatuto',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppDimensions.paddingS),
        for (var i = 0; i < members.length; i++) ...[
          Card(
            margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Miembro ${i + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (enabled && members.length > 1)
                        IconButton(
                          onPressed: () => onRemoveMember(i),
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Quitar',
                        ),
                    ],
                  ),
                  _DniSideTile(
                    label: 'Frente',
                    file: members[i].front,
                    enabled: enabled,
                    onPick: () => onPickMemberFront(i),
                    onClear: () {},
                  ),
                  const SizedBox(height: AppDimensions.paddingS),
                  _DniSideTile(
                    label: 'Dorso',
                    file: members[i].back,
                    enabled: enabled,
                    onPick: () => onPickMemberBack(i),
                    onClear: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
        OutlinedButton.icon(
          onPressed: enabled ? onAddMember : null,
          icon: const Icon(Icons.person_add_alt),
          label: const Text('Agregar miembro'),
          style: RegistrationStyles.outlineButton,
        ),
      ],
    );
  }
}

class MemberDniPick {
  PickedLocalFile? front;
  PickedLocalFile? back;

  MemberDniPick({this.front, this.back});
}

class _DniSideTile extends StatelessWidget {
  const _DniSideTile({
    required this.label,
    required this.file,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final PickedLocalFile? file;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (file?.path == null) {
      return OutlinedButton.icon(
        onPressed: enabled ? onPick : null,
        icon: const Icon(Icons.badge_outlined),
        label: Text('DNI $label'),
        style: RegistrationStyles.outlineButton,
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(file!.path!),
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.image, color: AppColors.primary),
        ),
      ),
      title: Text('DNI $label'),
      subtitle: Text(
        file!.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: enabled
          ? IconButton(
              icon: const Icon(Icons.close),
              onPressed: onClear,
            )
          : null,
      onTap: enabled ? onPick : null,
    );
  }
}
