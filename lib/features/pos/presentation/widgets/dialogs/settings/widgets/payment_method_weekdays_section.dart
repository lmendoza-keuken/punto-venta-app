import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/weekday_selector.dart';

class PaymentMethodWeekdaysSection extends StatefulWidget {
  const PaymentMethodWeekdaysSection({
    super.key,
    required this.enabledWeekdays,
    required this.onChanged,
    this.enabled = true,
  });

  final List<int> enabledWeekdays;
  final ValueChanged<List<int>> onChanged;
  final bool enabled;

  @override
  State<PaymentMethodWeekdaysSection> createState() =>
      _PaymentMethodWeekdaysSectionState();
}

class _PaymentMethodWeekdaysSectionState
    extends State<PaymentMethodWeekdaysSection> {
  late List<int> _enabledWeekdays;

  @override
  void initState() {
    super.initState();
    _enabledWeekdays = List<int>.from(widget.enabledWeekdays);
  }

  @override
  void didUpdateWidget(covariant PaymentMethodWeekdaysSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.enabledWeekdays, widget.enabledWeekdays) &&
        !listEquals(_enabledWeekdays, widget.enabledWeekdays)) {
      _enabledWeekdays = List<int>.from(widget.enabledWeekdays);
    }
  }

  void _onChanged(List<int> days) {
    setState(() => _enabledWeekdays = days);
    widget.onChanged(days);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.calendar_today_outlined,
      title: 'Días con descuento / recargo',
      subtitle: WeekdaySelector.summary(context, _enabledWeekdays),
      enabled: widget.enabled,
      children: [
        Text(
          'El % aplica solo en los días marcados.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        WeekdaySelector(
          selectedDays: _enabledWeekdays,
          enabled: widget.enabled,
          onChanged: _onChanged,
        ),
      ],
    );
  }
}
