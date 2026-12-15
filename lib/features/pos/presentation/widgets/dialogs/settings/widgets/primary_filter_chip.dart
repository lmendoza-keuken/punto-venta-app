import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';

/// Chip de selección inmediata, con primary sólido como el resto del diálogo.
class PrimaryFilterChip extends StatelessWidget {
  const PrimaryFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.showCheckmark = false,
    this.fillWidth = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool showCheckmark;
  final bool fillWidth;

  @override
  Widget build(BuildContext context) {
    final enabled = onSelected != null;
    final accent = enabled ? AppColors.primary : Colors.grey.shade500;
    final background = selected ? accent : Colors.grey.shade100;
    final foreground = selected ? Colors.white : Colors.grey.shade800;
    final border = selected ? accent : Colors.grey.shade300;

    final chip = Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? () => onSelected!(!selected) : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: fillWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showCheckmark && selected) ...[
                Icon(Icons.check, size: 14, color: foreground),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: enabled ? foreground : Colors.grey.shade500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!fillWidth) return chip;
    return SizedBox(width: double.infinity, child: chip);
  }
}
