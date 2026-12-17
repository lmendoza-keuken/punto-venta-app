import 'package:flutter/material.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/weekday_selector.dart';

Future<PaymentMethod?> resolvePaymentMethodCardSelection({
  required BuildContext context,
  required PaymentMethod method,
}) async {
  if (!method.hasCardTypes) {
    return method.copyWith(clearCardSelection: true);
  }

  final types = method.cardTypes!;
  PaymentCardType? card = types.length == 1 ? types.first : null;
  card ??= await showCardTypePickerDialog(
    context: context,
    paymentMethod: method,
    cardTypes: types,
  );
  if (card == null || !context.mounted) return null;

  final installments = card.installments;
  if (installments.isEmpty) {
    return method.copyWith(
      selectedCardType: card,
      selectedInstallment: null,
      clearCardSelection: false,
    );
  }

  PaymentInstallment? installment = installments.length == 1
      ? installments.first
      : null;
  installment ??= await showInstallmentPickerDialog(
    context: context,
    paymentMethod: method,
    cardType: card,
  );
  if (installment == null || !context.mounted) return null;

  return method.copyWith(
    selectedCardType: card,
    selectedInstallment: installment,
  );
}

Future<PaymentCardType?> showCardTypePickerDialog({
  required BuildContext context,
  required PaymentMethod paymentMethod,
  required List<PaymentCardType> cardTypes,
}) {
  return showDialog<PaymentCardType>(
    barrierDismissible: false,
    context: context,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.6;
      return AlertDialog(
        title: _PickerTitle(
          icon: Icons.credit_card,
          label: 'Tipo de tarjeta — ${paymentMethod.shortDescription}',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: double.maxFinite,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: cardTypes.map((card) {
                  return _SelectionTile(
                    leading: const _PickerBadge(icon: Icons.credit_card),
                    title: card.label,
                    subtitle: card.type,
                    onTap: () => Navigator.of(dialogContext).pop(card),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      );
    },
  );
}

Future<PaymentInstallment?> showInstallmentPickerDialog({
  required BuildContext context,
  required PaymentMethod paymentMethod,
  required PaymentCardType cardType,
}) {
  return showDialog<PaymentInstallment>(
    barrierDismissible: false,
    context: context,
    builder: (dialogContext) {
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.6;
      return AlertDialog(
        title: _PickerTitle(
          icon: Icons.payments_outlined,
          label: 'Cuotas — ${cardType.label}',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: double.maxFinite,
            maxHeight: maxHeight,
          ),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: cardType.installments.map((inst) {
                  final qty = inst.quantity;
                  final title = qty == 1 ? '1 cuota' : '$qty cuotas';
                  final discount = inst.discount ?? 0.0;
                  final subtitle = discount == 0
                      ? 'Sin ajuste'
                      : (discount > 0
                            ? 'Descuento ${discount.toStringAsFixed(2)}%'
                            : 'Recargo ${discount.abs().toStringAsFixed(2)}%');
                  final days = resolvedInstallmentWeekdays(
                    inst.discountEnabledWeekdays,
                  );
                  final daysHint = days.length == 7
                      ? null
                      : WeekdaySelector.summary(dialogContext, days);
                  final subtitleWithDays = daysHint == null
                      ? subtitle
                      : '$subtitle · $daysHint';
                  final percentLabel = discount == 0
                      ? null
                      : discount > 0
                      ? '-${discount.toStringAsFixed(2)}%'
                      : '+${discount.abs().toStringAsFixed(2)}%';
                  return _SelectionTile(
                    leading: _PickerBadge(label: '$qty'),
                    title: title,
                    subtitle: subtitleWithDays,
                    trailing: percentLabel == null
                        ? null
                        : Text(
                            percentLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                    onTap: () => Navigator.of(dialogContext).pop(inst),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
        ],
      );
    },
  );
}

class _PickerTitle extends StatelessWidget {
  const _PickerTitle({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _PickerBadge extends StatelessWidget {
  const _PickerBadge({this.icon, this.label});

  final IconData? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: icon != null
          ? Icon(icon, color: AppColors.primary, size: 20)
          : Text(
              label ?? '',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
    );
  }
}

class _SelectionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SelectionTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          mouseCursor: SystemMouseCursors.click,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
