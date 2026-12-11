import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/primary_filter_chip.dart';

/// Selector de días de la semana en dos filas (L–J / V–D).
class WeekdaySelector extends StatelessWidget {
  const WeekdaySelector({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.enabled = true,
    this.spacing = 8,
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

  void _toggleDay(int day, bool selected) {
    final next = List<int>.from(selectedDays);
    if (selected) {
      if (!next.contains(day)) next.add(day);
    } else {
      next.remove(day);
    }
    next.sort();
    onChanged(next);
  }

  Widget _buildRow(List<int> rowDays) {
    return Row(
      children: [
        for (var i = 0; i < rowDays.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          Expanded(
            child: PrimaryFilterChip(
              label: kWeekdayShortLabels[rowDays[i]]!,
              selected: selectedDays.contains(rowDays[i]),
              showCheckmark: false,
              fillWidth: true,
              onSelected: enabled
                  ? (value) => _toggleDay(rowDays[i], value)
                  : null,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = kAllWeekdays.toList();
    final split = (days.length + 1) ~/ 2;

    return Column(
      children: [
        _buildRow(days.sublist(0, split)),
        SizedBox(height: spacing),
        _buildRow(days.sublist(split)),
      ],
    );
  }
}
