import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';

/// FilterChip con color primary (evita el flash de secondaryContainer de M3).
class PrimaryFilterChip extends StatelessWidget {
  const PrimaryFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.showCheckmark = true,
    this.fillWidth = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool showCheckmark;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final chip = FilterChip(
      label: fillWidth
          ? SizedBox(
              width: double.infinity,
              child: Text(label, textAlign: TextAlign.center),
            )
          : Text(label),
      selected: selected,
      showCheckmark: showCheckmark,
      checkmarkColor: AppColors.primary,
      onSelected: onSelected,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      color: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.primary.withValues(alpha: 0.15);
        }
        return Colors.transparent;
      }),
      side: BorderSide(
        color: selected ? AppColors.primary : Colors.grey.shade300,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : Colors.black87,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    );

    if (!fillWidth) return chip;
    return SizedBox(width: double.infinity, child: chip);
  }
}
