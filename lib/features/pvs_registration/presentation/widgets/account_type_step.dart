import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';

class AccountTypeStep extends StatelessWidget {
  const AccountTypeStep({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final PvsAccountType? selected;
  final bool enabled;
  final ValueChanged<PvsAccountType> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final type in PvsAccountType.values) ...[
          _TypeTile(
            type: type,
            selected: selected == type,
            enabled: enabled,
            onTap: () => onSelected(type),
          ),
          const SizedBox(height: AppDimensions.paddingS),
        ],
        if (selected != null) ...[
          const SizedBox(height: AppDimensions.paddingM),
          Text(
            'Qué documentos se van a solicitar',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppDimensions.paddingS),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
            child: Material(
              color: AppColors.background,
              child: InkWell(
                onTap: () => _openFlyerPreview(context, selected!),
                child: Image.asset(
                  selected!.documentsFlyerAsset,
                  fit: BoxFit.fitWidth,
                  width: double.infinity,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.paddingXS),
          Text(
            'Tocá la imagen para ampliarla',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ],
    );
  }

  void _openFlyerPreview(BuildContext context, PvsAccountType type) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.all(AppDimensions.paddingM),
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Image.asset(
              type.documentsFlyerAsset,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.type,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PvsAccountType type;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.08)
          : AppColors.background,
      borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppDimensions.paddingM),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.borderRadiusM),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE0E0E0),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: AppDimensions.paddingM),
              Expanded(
                child: Text(
                  type.label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
