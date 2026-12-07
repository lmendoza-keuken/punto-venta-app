import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/config/feature_flags.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';

class RegistrationStatusView extends StatelessWidget {
  const RegistrationStatusView({
    super.key,
    required this.registration,
    required this.onGoHome,
    required this.onStartNew,
    this.onDebugClear,
    this.clearing = false,
  });

  final PvsExistingRegistration registration;
  final VoidCallback onGoHome;
  final VoidCallback onStartNew;
  final VoidCallback? onDebugClear;
  final bool clearing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final created = registration.createdAt;
    final createdText = created == null
        ? null
        : '${created.day.toString().padLeft(2, '0')}/'
            '${created.month.toString().padLeft(2, '0')}/'
            '${created.year} '
            '${created.hour.toString().padLeft(2, '0')}:'
            '${created.minute.toString().padLeft(2, '0')}';
    final showDebugClear = FeatureFlags.enablePvsRegistrationDebugClear &&
        onDebugClear != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          registration.isPending
              ? Icons.hourglass_top_outlined
              : Icons.mark_email_read_outlined,
          size: 56,
          color: AppColors.primary,
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Text(
          'Ya realizaste una solicitud de alta',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppDimensions.paddingS),
        Text(
          'Podés consultar el estado de tu última solicitud. '
          'Si necesitás, también podés iniciar otra alta.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: AppDimensions.paddingL),
        Material(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusRow(
                  label: 'Estado',
                  value: registration.statusLabel,
                ),
                if (registration.fantasyName != null &&
                    registration.fantasyName!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.paddingS),
                  _StatusRow(
                    label: 'Nombre de fantasía',
                    value: registration.fantasyName!.trim(),
                  ),
                ],
                if (registration.accountType != null &&
                    registration.accountType!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.paddingS),
                  _StatusRow(
                    label: 'Tipo de cuenta',
                    value: registration.accountType!.trim(),
                  ),
                ],
                if (createdText != null) ...[
                  const SizedBox(height: AppDimensions.paddingS),
                  _StatusRow(
                    label: 'Fecha de envío',
                    value: createdText,
                  ),
                ],
                const SizedBox(height: AppDimensions.paddingS),
                _StatusRow(
                  label: 'ID solicitud',
                  value: registration.id,
                  mono: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.paddingL),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: clearing ? null : onStartNew,
            icon: const Icon(Icons.add),
            label: const Text('Nueva solicitud de alta'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppDimensions.borderRadiusM),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.paddingS),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: clearing ? null : onGoHome,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppDimensions.borderRadiusM),
              ),
            ),
            child: const Text('Volver al inicio'),
          ),
        ),
        if (showDebugClear) ...[
          const SizedBox(height: AppDimensions.paddingM),
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: clearing
                  ? null
                  : () => _confirmDebugClear(context),
              icon: clearing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.bug_report_outlined),
              label: Text(
                clearing
                    ? 'Eliminando…'
                    : 'DEBUG: limpiar solicitud',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDebugClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpiar solicitud (debug)'),
        content: const Text(
          'Se va a borrar el documento en Firestore y los archivos '
          'en Storage de esta solicitud. ¿Continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onDebugClear?.call();
    }
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFamily: mono ? 'monospace' : null,
                ),
          ),
        ),
      ],
    );
  }
}
