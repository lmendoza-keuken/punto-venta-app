import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';

class PaymentMethodTicketSection extends StatefulWidget {
  const PaymentMethodTicketSection({
    super.key,
    required this.displayMode,
    required this.onChanged,
    this.enabled = true,
  });

  final PaymentAdjustmentDisplayMode displayMode;
  final ValueChanged<PaymentAdjustmentDisplayMode> onChanged;
  final bool enabled;

  @override
  State<PaymentMethodTicketSection> createState() =>
      _PaymentMethodTicketSectionState();
}

class _PaymentMethodTicketSectionState
    extends State<PaymentMethodTicketSection> {
  late PaymentAdjustmentDisplayMode _displayMode;

  @override
  void initState() {
    super.initState();
    _displayMode = widget.displayMode;
  }

  @override
  void didUpdateWidget(covariant PaymentMethodTicketSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.displayMode != widget.displayMode &&
        _displayMode != widget.displayMode) {
      _displayMode = widget.displayMode;
    }
  }

  void _select(PaymentAdjustmentDisplayMode mode) {
    if (!widget.enabled || _displayMode == mode) return;
    setState(() => _displayMode = mode);
    widget.onChanged(mode);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.receipt_long,
      title: 'Ticket',
      subtitle: _displayMode.label,
      enabled: widget.enabled,
      children: [
        Text(
          'Cómo mostrar desc. / recargo',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        for (final mode in PaymentAdjustmentDisplayMode.values) ...[
          _TicketModeOption(
            mode: mode,
            selected: _displayMode == mode,
            enabled: widget.enabled,
            onTap: () => _select(mode),
          ),
          if (mode != PaymentAdjustmentDisplayMode.values.last)
            const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _TicketModeOption extends StatelessWidget {
  const _TicketModeOption({
    required this.mode,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PaymentAdjustmentDisplayMode mode;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = enabled ? AppColors.primary : Colors.grey.shade500;
    final background = selected ? accent : Colors.grey.shade100;
    final foreground = selected ? Colors.white : Colors.grey.shade800;
    final border = selected ? accent : Colors.grey.shade300;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mode.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: enabled ? foreground : Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                mode.helperText,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? Colors.white.withValues(alpha: enabled ? 0.9 : 0.85)
                      : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
