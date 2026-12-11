import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/confirmation_helpers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/primary_filter_chip.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/weekday_selector.dart';

class PaymentMethodSettingsCard extends StatelessWidget {
  const PaymentMethodSettingsCard({
    super.key,
    required this.paymentMethod,
    required this.branches,
    required this.selectedBranchIds,
    required this.enabledWeekdays,
    required this.displayMode,
    required this.onBranchesChanged,
    required this.onWeekdaysChanged,
    required this.onDisplayModeChanged,
    this.enabled = true,
    this.initiallyExpanded = false,
  });

  final PaymentMethod paymentMethod;
  final List<Branch> branches;
  final List<int> selectedBranchIds;
  final List<int> enabledWeekdays;
  final PaymentAdjustmentDisplayMode displayMode;
  final ValueChanged<List<int>> onBranchesChanged;
  final ValueChanged<List<int>> onWeekdaysChanged;
  final ValueChanged<PaymentAdjustmentDisplayMode> onDisplayModeChanged;
  final bool enabled;
  final bool initiallyExpanded;

  static String branchesSummary(
    List<Branch> branches,
    List<int> selectedIds,
  ) {
    if (selectedIds.isEmpty) return 'Ninguna sucursal';
    final names = branches
        .where((b) => selectedIds.contains(b.id))
        .map((b) => b.name)
        .toList();
    if (names.isEmpty) return '${selectedIds.length} seleccionada(s)';
    if (names.length <= 2) return names.join(', ');
    return '${names.take(2).join(', ')} +${names.length - 2}';
  }

  void _toggleBranch(int branchId, bool selected) {
    if (selected) {
      onBranchesChanged([...selectedBranchIds, branchId]);
    } else {
      onBranchesChanged(
        selectedBranchIds.where((id) => id != branchId).toList(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          maintainState: true,
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Icon(
              getPaymentMethodIcon(
                paymentMethod.description,
                paymentMethod.shortDescription,
              ),
              color: AppColors.primary,
            ),
          ),
          title: Text(
            paymentMethod.shortDescription,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            paymentMethod.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            SettingsExpandableSection(
              icon: Icons.storefront_outlined,
              title: 'Sucursales',
              subtitle: branchesSummary(branches, selectedBranchIds),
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
                  children: branches.map((branch) {
                    final isSelected = selectedBranchIds.contains(branch.id);
                    return PrimaryFilterChip(
                      label: branch.name,
                      selected: isSelected,
                      onSelected: enabled
                          ? (value) => _toggleBranch(branch.id, value)
                          : null,
                    );
                  }).toList(),
                ),
              ],
            ),
            Divider(height: 0.2, color: Colors.grey.shade300, thickness: 0.2),
            SettingsExpandableSection(
              icon: Icons.calendar_today_outlined,
              title: 'Días con descuento / recargo',
              subtitle: WeekdaySelector.summary(enabledWeekdays),
              children: [
                Text(
                  'Sin días seleccionados el % no aplica.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 10),
                WeekdaySelector(
                  selectedDays: enabledWeekdays,
                  enabled: enabled,
                  onChanged: onWeekdaysChanged,
                ),
              ],
            ),
            Divider(height: 0.2, color: Colors.grey.shade300, thickness: 0.2),
            SettingsExpandableSection(
              icon: Icons.receipt_long,
              title: 'Ticket',
              subtitle: displayMode.label,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: DropdownButtonFormField<PaymentAdjustmentDisplayMode>(
                    initialValue: displayMode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Cómo mostrar desc. / recargo',
                      border: const OutlineInputBorder(),
                      helperText: displayMode.helperText,
                      isDense: true,
                    ),
                    items: PaymentAdjustmentDisplayMode.values
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              m.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: enabled
                        ? (value) {
                            if (value == null) return;
                            onDisplayModeChanged(value);
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
