import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/confirmation_helpers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_branches_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_card_types_admin_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_local_config_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_ticket_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_weekdays_section.dart';

class PaymentMethodSettingsCard extends StatefulWidget {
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
    required this.discountController,
    required this.adjustmentKind,
    required this.onAdjustmentKindChanged,
    required this.cardTypes,
    required this.onCardTypesChanged,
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
  final TextEditingController discountController;
  final PaymentAdjustmentKind adjustmentKind;
  final ValueChanged<PaymentAdjustmentKind> onAdjustmentKindChanged;
  final List<PaymentCardTypeAdmin> cardTypes;
  final ValueChanged<List<PaymentCardTypeAdmin>> onCardTypesChanged;
  final bool enabled;
  final bool initiallyExpanded;

  static String branchesSummary(List<Branch> branches, List<int> selectedIds) {
    return PaymentMethodBranchesSection.summary(branches, selectedIds);
  }

  @override
  State<PaymentMethodSettingsCard> createState() =>
      _PaymentMethodSettingsCardState();
}

class _PaymentMethodSettingsCardState extends State<PaymentMethodSettingsCard> {
  late bool _bodyBuilt;
  late bool _expanded;
  late List<PaymentCardTypeAdmin> _cardTypes;

  @override
  void initState() {
    super.initState();
    _bodyBuilt = widget.initiallyExpanded;
    _expanded = widget.initiallyExpanded;
    _cardTypes = List<PaymentCardTypeAdmin>.from(widget.cardTypes);
  }

  @override
  void didUpdateWidget(covariant PaymentMethodSettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.cardTypes, widget.cardTypes) &&
        !identical(_cardTypes, widget.cardTypes)) {
      _cardTypes = List<PaymentCardTypeAdmin>.from(widget.cardTypes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expandedFill = AppColors.primary.withValues(alpha: 0.03);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: _expanded ? expandedFill : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: _expanded
              ? AppColors.primary.withValues(alpha: 0.45)
              : Colors.grey.shade200,
          width: _expanded ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          maintainState: true,
          initiallyExpanded: widget.initiallyExpanded,
          onExpansionChanged: (expanded) {
            setState(() {
              _expanded = expanded;
              if (expanded) _bodyBuilt = true;
            });
          },
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Icon(
              getPaymentMethodIcon(
                widget.paymentMethod.description,
                widget.paymentMethod.shortDescription,
              ),
              color: AppColors.primary,
            ),
          ),
          title: Text(
            widget.paymentMethod.shortDescription,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            widget.paymentMethod.description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          children: _bodyBuilt
              ? [
                  if (!adminCardsHaveInstallments(_cardTypes)) ...[
                    PaymentMethodLocalConfigSection(
                      discountController: widget.discountController,
                      adjustmentKind: widget.adjustmentKind,
                      onAdjustmentKindChanged: widget.onAdjustmentKindChanged,
                      enabled: widget.enabled,
                    ),
                    Divider(
                      height: 0.2,
                      color: Colors.grey.shade300,
                      thickness: 0.2,
                    ),
                  ],
                  PaymentMethodCardTypesAdminSection(
                    paymentMethodId: widget.paymentMethod.id,
                    cards: _cardTypes,
                    defaultWeekdays: defaultInstallmentWeekdays(
                      widget.enabledWeekdays,
                    ),
                    onChanged: (cards) {
                      setState(() => _cardTypes = cards);
                      widget.onCardTypesChanged(cards);
                    },
                    enabled: widget.enabled,
                  ),
                  Divider(
                    height: 0.2,
                    color: Colors.grey.shade300,
                    thickness: 0.2,
                  ),
                  PaymentMethodBranchesSection(
                    branches: widget.branches,
                    selectedBranchIds: widget.selectedBranchIds,
                    enabled: widget.enabled,
                    onChanged: widget.onBranchesChanged,
                  ),
                  if (!adminCardsHaveInstallments(_cardTypes)) ...[
                    Divider(
                      height: 0.2,
                      color: Colors.grey.shade300,
                      thickness: 0.2,
                    ),
                    PaymentMethodWeekdaysSection(
                      enabledWeekdays: widget.enabledWeekdays,
                      enabled: widget.enabled,
                      onChanged: widget.onWeekdaysChanged,
                    ),
                  ],
                  Divider(
                    height: 0.2,
                    color: Colors.grey.shade300,
                    thickness: 0.2,
                  ),
                  PaymentMethodTicketSection(
                    displayMode: widget.displayMode,
                    enabled: widget.enabled,
                    onChanged: widget.onDisplayModeChanged,
                  ),
                ]
              : const <Widget>[],
        ),
      ),
    );
  }
}
