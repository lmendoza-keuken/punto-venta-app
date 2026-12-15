import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

/// Selector de días de la semana en una fila de 7 columnas iguales.
class WeekdaySelector extends StatefulWidget {
  const WeekdaySelector({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.enabled = true,
    this.spacing = 6,
  });

  final List<int> selectedDays;
  final ValueChanged<List<int>> onChanged;
  final bool enabled;
  final double spacing;

  static String summary(List<int> days) {
    if (days.isEmpty) return 'Ningún día (sin %)';
    if (days.length == 7) return 'Todos los días';
    final sorted = [...days]..sort();
    return sorted.map((d) => kWeekdayShortLabels[d]).join(', ');
  }

  @override
  State<WeekdaySelector> createState() => _WeekdaySelectorState();
}

class _WeekdaySelectorState extends State<WeekdaySelector> {
  late List<int> _selectedDays;

  @override
  void initState() {
    super.initState();
    _selectedDays = List<int>.from(widget.selectedDays);
  }

  @override
  void didUpdateWidget(covariant WeekdaySelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.selectedDays, widget.selectedDays) &&
        !listEquals(_selectedDays, widget.selectedDays)) {
      _selectedDays = List<int>.from(widget.selectedDays);
    }
  }

  void _emit(List<int> next) {
    setState(() => _selectedDays = next);
    widget.onChanged(next);
  }

  void _toggleDay(int day) {
    final next = List<int>.from(_selectedDays);
    if (next.contains(day)) {
      next.remove(day);
    } else {
      next.add(day);
    }
    next.sort();
    _emit(next);
  }

  String get _statusLabel {
    if (_selectedDays.isEmpty) return 'Ningún día habilitado';
    if (_selectedDays.length == 7) return 'Los 7 días habilitados';
    return '${_selectedDays.length} de 7 días habilitados';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _statusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _selectedDays.isEmpty
                      ? (widget.enabled
                            ? Colors.orange.shade800
                            : Colors.grey.shade600)
                      : Colors.grey.shade700,
                ),
              ),
            ),
            _QuickDayAction(
              label: 'Todos',
              selected: _selectedDays.length == 7,
              enabled: widget.enabled,
              onTap: widget.enabled
                  ? () => _emit(List<int>.from(kAllWeekdays))
                  : null,
            ),
            const SizedBox(width: 6),
            _QuickDayAction(
              label: 'Ninguno',
              selected: _selectedDays.isEmpty,
              enabled: widget.enabled,
              onTap: widget.enabled ? () => _emit(const []) : null,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < kAllWeekdays.length; i++) ...[
              if (i > 0) SizedBox(width: widget.spacing),
              Expanded(
                child: _WeekdayCell(
                  label: kWeekdayShortLabels[kAllWeekdays[i]]!,
                  selected: _selectedDays.contains(kAllWeekdays[i]),
                  enabled: widget.enabled,
                  onTap: () => _toggleDay(kAllWeekdays[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _WeekdayCell extends StatelessWidget {
  const _WeekdayCell({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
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
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: enabled ? foreground : Colors.grey.shade500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickDayAction extends StatelessWidget {
  const _QuickDayAction({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = enabled ? AppColors.primary : Colors.grey.shade600;
    return Material(
      color: selected ? accent.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? accent : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}
