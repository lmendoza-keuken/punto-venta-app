import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

/// Selector de días de la semana en una fila de 7 columnas iguales.
///
/// Orden: [MaterialLocalizations.firstDayOfWeekIndex].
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

  /// Resumen localizado de los días elegidos (`DateTime.weekday` 1…7).
  static String summary(BuildContext context, List<int> days) {
    if (days.isEmpty) return 'Ningún día (sin %)';
    if (days.length == 7) return 'Todos los días';
    final order = orderedWeekdaysForDevice(context);
    final selected = days.toSet();
    return [
      for (final d in order)
        if (selected.contains(d)) weekdayShortLabel(context, d),
    ].join(', ');
  }

  @override
  State<WeekdaySelector> createState() => _WeekdaySelectorState();
}

/// `MaterialLocalizations.firstDayOfWeekIndex` (0=dom) → `DateTime.weekday`.
List<int> orderedWeekdaysForDevice(BuildContext context) {
  final firstIndex = MaterialLocalizations.of(context).firstDayOfWeekIndex;
  return [
    for (var i = 0; i < 7; i++)
      _sundayBasedIndexToWeekday((firstIndex + i) % 7),
  ];
}

/// Abreviatura de ~3 letras del día según locale del dispositivo (`lun`, `Mon`).
String weekdayShortLabel(BuildContext context, int weekday) {
  final locale = Localizations.localeOf(context).toString();
  final now = DateTime.now();
  final date = now.add(Duration(days: (weekday - now.weekday + 7) % 7));
  var label = DateFormat.E(locale).format(date).replaceAll('.', '').trim();
  if (label.length > 3) label = label.substring(0, 3);
  if (label.isEmpty) return label;
  return '${label[0].toUpperCase()}${label.substring(1).toLowerCase()}';
}

int _sundayBasedIndexToWeekday(int index) =>
    index == 0 ? DateTime.sunday : index;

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
    final orderedDays = orderedWeekdaysForDevice(context);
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
            for (var i = 0; i < orderedDays.length; i++) ...[
              if (i > 0) SizedBox(width: widget.spacing),
              Expanded(
                child: _WeekdayCell(
                  label: weekdayShortLabel(context, orderedDays[i]),
                  selected: _selectedDays.contains(orderedDays[i]),
                  enabled: widget.enabled,
                  onTap: () => _toggleDay(orderedDays[i]),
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
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: enabled ? foreground : Colors.grey.shade500,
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
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? AppColors.primary
            : (enabled ? Colors.grey.shade700 : Colors.grey.shade500),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}
