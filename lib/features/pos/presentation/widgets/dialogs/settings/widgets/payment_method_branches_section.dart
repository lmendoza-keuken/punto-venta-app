import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/primary_filter_chip.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';

class PaymentMethodBranchesSection extends StatefulWidget {
  const PaymentMethodBranchesSection({
    super.key,
    required this.branches,
    required this.selectedBranchIds,
    required this.onChanged,
    this.enabled = true,
  });

  final List<Branch> branches;
  final List<int> selectedBranchIds;
  final ValueChanged<List<int>> onChanged;
  final bool enabled;

  static String summary(List<Branch> branches, List<int> selectedIds) {
    if (selectedIds.isEmpty) return 'Ninguna sucursal';
    final names = branches
        .where((b) => selectedIds.contains(b.id))
        .map((b) => b.name)
        .toList();
    if (names.isEmpty) return '${selectedIds.length} seleccionada(s)';
    if (names.length <= 2) return names.join(', ');
    return '${names.take(2).join(', ')} +${names.length - 2}';
  }

  @override
  State<PaymentMethodBranchesSection> createState() =>
      _PaymentMethodBranchesSectionState();
}

class _PaymentMethodBranchesSectionState
    extends State<PaymentMethodBranchesSection> {
  late List<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = List<int>.from(widget.selectedBranchIds);
  }

  @override
  void didUpdateWidget(covariant PaymentMethodBranchesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.selectedBranchIds, widget.selectedBranchIds) &&
        !listEquals(_selectedIds, widget.selectedBranchIds)) {
      _selectedIds = List<int>.from(widget.selectedBranchIds);
    }
  }

  void _toggle(int branchId, bool selected) {
    final next = List<int>.from(_selectedIds);
    if (selected) {
      if (!next.contains(branchId)) next.add(branchId);
    } else {
      next.remove(branchId);
    }
    setState(() => _selectedIds = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.storefront_outlined,
      title: 'Sucursales',
      subtitle: PaymentMethodBranchesSection.summary(
        widget.branches,
        _selectedIds,
      ),
      enabled: widget.enabled,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Habilitado en',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: widget.branches.map((branch) {
            final isSelected = _selectedIds.contains(branch.id);
            return PrimaryFilterChip(
              label: branch.name,
              selected: isSelected,
              onSelected: widget.enabled
                  ? (value) => _toggle(branch.id, value)
                  : null,
            );
          }).toList(),
        ),
      ],
    );
  }
}
