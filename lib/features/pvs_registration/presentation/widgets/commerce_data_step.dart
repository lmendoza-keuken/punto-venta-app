import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/pvs_address_map.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/widgets/registration_styles.dart';

class CommerceDataStep extends StatelessWidget {
  const CommerceDataStep({
    super.key,
    required this.formKey,
    required this.accountType,
    required this.fantasyNameController,
    required this.emailController,
    required this.phoneController,
    required this.addressController,
    required this.contactNameController,
    required this.enabled,
    required this.latitude,
    required this.longitude,
    required this.locating,
    required this.onSearchAddress,
    required this.onCaptureLocation,
    required this.onClearLocation,
  });

  final GlobalKey<FormState> formKey;
  final PvsAccountType accountType;
  final TextEditingController fantasyNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController contactNameController;
  final bool enabled;
  final double? latitude;
  final double? longitude;
  final bool locating;
  final VoidCallback onSearchAddress;
  final VoidCallback onCaptureLocation;
  final VoidCallback onClearLocation;

  bool get _hasCoords => latitude != null && longitude != null;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        children: [
          if (accountType == PvsAccountType.sociedades) ...[
            TextFormField(
              controller: contactNameController,
              enabled: enabled,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Principal personal de contacto',
                hintText: 'Nombre y apellido',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requerido' : null,
            ),
            const SizedBox(height: AppDimensions.paddingM),
          ],
          TextFormField(
            controller: fantasyNameController,
            enabled: enabled,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nombre de fantasía',
              hintText: 'Tal como figura en el comercio',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
          ),
          const SizedBox(height: AppDimensions.paddingM),
          TextFormField(
            controller: emailController,
            enabled: enabled,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              hintText: 'Dirección de e-mail de contacto',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty) return 'Requerido';
              if (!value.contains('@')) return 'Email inválido';
              return null;
            },
          ),
          const SizedBox(height: AppDimensions.paddingM),
          TextFormField(
            controller: phoneController,
            enabled: enabled,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Número de celular',
              hintText: 'Para comunicaciones',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
              if (digits.length < 8) return 'Ingresá un celular válido';
              return null;
            },
          ),
          const SizedBox(height: AppDimensions.paddingM),
          TextFormField(
            controller: addressController,
            enabled: enabled,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Domicilio exacto del local',
              hintText: 'Ej: Av. Corrientes 1234, CABA',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Requerido' : null,
          ),
          const SizedBox(height: AppDimensions.paddingS),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: enabled && !locating ? onSearchAddress : null,
                  icon: locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(locating ? 'Buscando…' : 'Buscar en mapa'),
                  style: RegistrationStyles.outlineButton,
                ),
              ),
              const SizedBox(width: AppDimensions.paddingS),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: enabled && !locating ? onCaptureLocation : null,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Ubicación actual'),
                  style: RegistrationStyles.outlineButton,
                ),
              ),
            ],
          ),
          if (_hasCoords) ...[
            const SizedBox(height: AppDimensions.paddingS),
            PvsAddressMap(
              latitude: latitude!,
              longitude: longitude!,
            ),
            const SizedBox(height: AppDimensions.paddingS),
            Material(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.place_outlined),
                title: Text(
                  '${latitude!.toStringAsFixed(6)}, '
                  '${longitude!.toStringAsFixed(6)}',
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                subtitle: const Text('Coordenadas del local'),
                trailing: enabled
                    ? IconButton(
                        tooltip: 'Quitar coordenadas',
                        onPressed: onClearLocation,
                        icon: const Icon(Icons.close),
                      )
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
