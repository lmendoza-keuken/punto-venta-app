import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_adjustment_percent_field.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_expandable_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/settings_info_banner.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/weekday_selector.dart';

/// Tipo de tarjeta: solo letras en minúscula (`visa`, `amex`).
final _cardTypeKeyPattern = RegExp(r'^[a-z]+$');

String? validateCardTypeKey(
  String type, {
  required Set<String> occupiedTypes,
}) {
  if (type.isEmpty) return 'Ingresá el tipo de tarjeta';
  if (!_cardTypeKeyPattern.hasMatch(type)) {
    return 'Solo letras, sin números, espacios ni caracteres especiales';
  }
  if (occupiedTypes.contains(type)) {
    return 'Ya existe ese tipo de tarjeta en este método';
  }
  return null;
}

List<TextInputFormatter> get _cardTypeInputFormatters => [
  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
  _LowerCaseTextInputFormatter(),
];

class _LowerCaseTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toLowerCase(),
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}

class PaymentMethodCardTypesAdminSection extends StatefulWidget {
  const PaymentMethodCardTypesAdminSection({
    super.key,
    required this.paymentMethodId,
    required this.cards,
    required this.onChanged,
    this.defaultWeekdays = kAllWeekdays,
    this.enabled = true,
  });

  final int paymentMethodId;
  final List<PaymentCardTypeAdmin> cards;
  final ValueChanged<List<PaymentCardTypeAdmin>> onChanged;
  final List<int> defaultWeekdays;
  final bool enabled;

  static String summary(List<PaymentCardTypeAdmin> cards) {
    if (cards.isEmpty) return 'Sin tarjetas';
    if (cards.length == 1) return cards.first.label;
    return '${cards.length} tarjetas';
  }

  @override
  State<PaymentMethodCardTypesAdminSection> createState() =>
      _PaymentMethodCardTypesAdminSectionState();
}

class _PaymentMethodCardTypesAdminSectionState
    extends State<PaymentMethodCardTypesAdminSection> {
  late List<PaymentCardTypeAdmin> _cards;

  @override
  void initState() {
    super.initState();
    _cards = List<PaymentCardTypeAdmin>.from(widget.cards);
  }

  @override
  void didUpdateWidget(covariant PaymentMethodCardTypesAdminSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.cards, widget.cards) &&
        !identical(_cards, widget.cards)) {
      _cards = List<PaymentCardTypeAdmin>.from(widget.cards);
    }
  }

  void _emit(List<PaymentCardTypeAdmin> next) {
    setState(() => _cards = next);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsExpandableSection(
      icon: Icons.credit_card,
      title: 'Tarjetas y cuotas',
      subtitle: PaymentMethodCardTypesAdminSection.summary(_cards),
      enabled: widget.enabled,
      children: [
        _CardTypesBody(
          paymentMethodId: widget.paymentMethodId,
          cards: _cards,
          defaultWeekdays: widget.defaultWeekdays,
          enabled: widget.enabled,
          onChanged: _emit,
        ),
      ],
    );
  }
}

class _CardTypesBody extends StatelessWidget {
  const _CardTypesBody({
    required this.paymentMethodId,
    required this.cards,
    required this.defaultWeekdays,
    required this.enabled,
    required this.onChanged,
  });

  final int paymentMethodId;
  final List<PaymentCardTypeAdmin> cards;
  final List<int> defaultWeekdays;
  final bool enabled;
  final ValueChanged<List<PaymentCardTypeAdmin>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Las tarjetas quedan vinculadas a este método. Se guardan al confirmar el diálogo.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 10),
        if (cards.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Este método no tiene tarjetas.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          )
        else
          ...cards.asMap().entries.map(
            (entry) => _CardTypeTile(
              card: entry.value,
              enabled: enabled,
              onEdit: () async {
                final draft = await showDialog<_EditCardDraft>(
                  context: context,
                  builder: (_) => _EditCardTypeDialog(
                    card: entry.value,
                    occupiedTypes: {
                      for (final other in cards.asMap().entries)
                        if (other.key != entry.key)
                          other.value.type.toLowerCase(),
                    },
                  ),
                );
                if (draft == null) return;
                final type = draft.type.trim().toLowerCase();
                if (type.isEmpty) return;
                final next = List<PaymentCardTypeAdmin>.from(cards);
                next[entry.key] = entry.value.copyWith(
                  type: type,
                  description: draft.description.trim(),
                );
                onChanged(next);
              },
              onDelete: () async {
                final confirmed = await _confirm(
                  context,
                  title: 'Eliminar tarjeta',
                  message:
                      'Se eliminará ${entry.value.label} y todas sus cuotas al guardar.',
                );
                if (confirmed != true) return;
                final next = List<PaymentCardTypeAdmin>.from(cards)
                  ..removeAt(entry.key);
                onChanged(next);
              },
              onAddInstallment: () async {
                final draft = await showDialog<_InstallmentDraft>(
                  context: context,
                  builder: (_) => _InstallmentFormDialog(
                    defaultWeekdays: defaultWeekdays,
                    occupiedQuantities: {
                      for (final item in entry.value.installments)
                        item.quantity,
                    },
                  ),
                );
                if (draft == null) return;
                if (draft.quantity <= 0) return;
                if (entry.value.installments.any(
                  (item) => item.quantity == draft.quantity,
                )) {
                  return;
                }
                final next = List<PaymentCardTypeAdmin>.from(cards);
                next[entry.key] = entry.value.copyWith(
                  installments: [
                    ...entry.value.installments,
                    PaymentInstallmentAdmin(
                      quantity: draft.quantity,
                      discount: draft.discount,
                      discountEnabledWeekdays: draft.weekdays,
                    ),
                  ],
                );
                onChanged(next);
              },
              onEditInstallment: (installmentIndex) async {
                final installment = entry.value.installments[installmentIndex];
                final draft = await showDialog<_InstallmentDraft>(
                  context: context,
                  builder: (_) => _InstallmentFormDialog(
                    installment: installment,
                    defaultWeekdays: defaultWeekdays,
                    occupiedQuantities: {
                      for (final item
                          in entry.value.installments.asMap().entries)
                        if (item.key != installmentIndex) item.value.quantity,
                    },
                  ),
                );
                if (draft == null) return;
                if (draft.quantity <= 0) return;
                if (entry.value.installments.asMap().entries.any(
                  (item) =>
                      item.key != installmentIndex &&
                      item.value.quantity == draft.quantity,
                )) {
                  return;
                }
                final installments = List<PaymentInstallmentAdmin>.from(
                  entry.value.installments,
                );
                installments[installmentIndex] = installment.copyWith(
                  quantity: draft.quantity,
                  discount: draft.discount,
                  discountEnabledWeekdays: draft.weekdays,
                );
                final next = List<PaymentCardTypeAdmin>.from(cards);
                next[entry.key] = entry.value.copyWith(
                  installments: installments,
                );
                onChanged(next);
              },
              onDeleteInstallment: (installmentIndex) async {
                final installment = entry.value.installments[installmentIndex];
                final confirmed = await _confirm(
                  context,
                  title: 'Eliminar cuota',
                  message:
                      'Se eliminará la cuota de ${installment.quantity} al guardar.',
                );
                if (confirmed != true) return;
                final installments = List<PaymentInstallmentAdmin>.from(
                  entry.value.installments,
                )..removeAt(installmentIndex);
                final next = List<PaymentCardTypeAdmin>.from(cards);
                next[entry.key] = entry.value.copyWith(
                  installments: installments,
                );
                onChanged(next);
              },
            ),
          ),
        const SizedBox(height: 8),
        _AddCardTypeButton(
          enabled: enabled,
          onPressed: () async {
            final draft = await showDialog<_CreateCardDraft>(
              context: context,
              builder: (_) => _CreateCardTypeDialog(
                defaultWeekdays: defaultWeekdays,
                occupiedTypes: {
                  for (final card in cards) card.type.toLowerCase(),
                },
              ),
            );
            if (draft == null) return;
            final type = draft.type.trim().toLowerCase();
            final typeError = validateCardTypeKey(
              type,
              occupiedTypes: {
                for (final card in cards) card.type.toLowerCase(),
              },
            );
            if (typeError != null) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(typeError)));
              return;
            }
            if (draft.installments.any((item) => item.quantity <= 0)) {
              return;
            }
            onChanged([
              ...cards,
              PaymentCardTypeAdmin(
                paymentMethodId: paymentMethodId,
                type: type,
                description: draft.description,
                installments: draft.installments,
              ),
            ]);
          },
        ),
      ],
    );
  }
}

class _AddCardTypeButton extends StatelessWidget {
  const _AddCardTypeButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = enabled ? AppColors.primary : Colors.grey.shade500;
    return Material(
      color: AppColors.primary.withValues(alpha: enabled ? 0.08 : 0.04),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: enabled ? 0.35 : 0.15),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 18, color: foreground),
              const SizedBox(width: 6),
              Text(
                'Agregar tarjeta',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardTypeTile extends StatelessWidget {
  const _CardTypeTile({
    required this.card,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
    required this.onAddInstallment,
    required this.onEditInstallment,
    required this.onDeleteInstallment,
  });

  final PaymentCardTypeAdmin card;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddInstallment;
  final ValueChanged<int> onEditInstallment;
  final ValueChanged<int> onDeleteInstallment;

  String get _badge {
    final source = card.label.trim().isEmpty ? card.type : card.label;
    if (source.isEmpty) return '?';
    return source.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final accent = enabled ? AppColors.primary : Colors.grey.shade600;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _badge,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.type,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      card.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              _CardIconButton(
                tooltip: 'Editar tarjeta',
                icon: Icons.edit_outlined,
                enabled: enabled,
                onPressed: onEdit,
              ),
              _CardIconButton(
                tooltip: 'Eliminar tarjeta',
                icon: Icons.delete_outline,
                enabled: enabled,
                onPressed: onDelete,
                color: AppColors.error,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (card.installments.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Sin cuotas',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            )
          else
            ...card.installments.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _InstallmentRow(
                  installment: entry.value,
                  enabled: enabled,
                  onEdit: () => onEditInstallment(entry.key),
                  onDelete: () => onDeleteInstallment(entry.key),
                ),
              ),
            ),
          _AddInstallmentButton(enabled: enabled, onPressed: onAddInstallment),
        ],
      ),
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.installment,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });

  final PaymentInstallmentAdmin installment;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final discount = installment.discount ?? 0;
    final absLabel = formatAbsolutePercent(discount);
    final discountLabel = discount == 0
        ? 'Sin ajuste'
        : discount > 0
        ? 'Desc. $absLabel%'
        : 'Recargo $absLabel%';
    final discountColor = discount == 0
        ? Colors.grey.shade700
        : discount > 0
        ? AppColors.success
        : AppColors.error;
    final quantityLabel = installment.quantity == 1
        ? '1 cuota'
        : '${installment.quantity} cuotas';
    final daysLabel = WeekdaySelector.summary(
      context,
      resolvedInstallmentWeekdays(installment.discountEnabledWeekdays),
    );

    final accent = enabled ? AppColors.primary : Colors.grey.shade600;
    return Material(
      color: Colors.grey.shade50,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onEdit : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${installment.quantity}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            quantityLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          discountLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: discountColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      daysLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              _CardIconButton(
                tooltip: 'Editar cuota',
                icon: Icons.edit_outlined,
                enabled: enabled,
                onPressed: onEdit,
              ),
              _CardIconButton(
                tooltip: 'Eliminar cuota',
                icon: Icons.close,
                enabled: enabled,
                onPressed: onDelete,
                color: AppColors.error,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddInstallmentButton extends StatelessWidget {
  const _AddInstallmentButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final foreground = enabled ? AppColors.primary : Colors.grey.shade500;
    return Material(
      color: AppColors.primary.withValues(alpha: enabled ? 0.08 : 0.04),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(10),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: enabled ? 0.28 : 0.12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 16, color: foreground),
              const SizedBox(width: 6),
              Text(
                'Agregar cuota',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogTitle extends StatelessWidget {
  const _DialogTitle({required this.icon, required this.label});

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
        Expanded(child: Text(label)),
      ],
    );
  }
}

class _CardIconButton extends StatelessWidget {
  const _CardIconButton({
    required this.tooltip,
    required this.icon,
    required this.enabled,
    required this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = !enabled
        ? Colors.grey.shade400
        : (color ?? Colors.grey.shade700);
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      onPressed: enabled ? onPressed : null,
      icon: Icon(icon, size: 18, color: foreground),
    );
  }
}

class _CreateCardDraft {
  const _CreateCardDraft({
    required this.type,
    required this.description,
    required this.installments,
  });

  final String type;
  final String? description;
  final List<PaymentInstallmentAdmin> installments;
}

class _EditCardDraft {
  const _EditCardDraft({required this.type, required this.description});

  final String type;
  final String description;
}

class _InstallmentDraft {
  const _InstallmentDraft({
    required this.quantity,
    required this.discount,
    required this.weekdays,
  });

  final int quantity;
  final double discount;
  final List<int> weekdays;
}

class _CreateCardTypeDialog extends StatefulWidget {
  const _CreateCardTypeDialog({
    required this.defaultWeekdays,
    this.occupiedTypes = const {},
  });

  final List<int> defaultWeekdays;
  final Set<String> occupiedTypes;

  @override
  State<_CreateCardTypeDialog> createState() => _CreateCardTypeDialogState();
}

class _CreateCardTypeDialogState extends State<_CreateCardTypeDialog> {
  final _typeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _discountController = TextEditingController(text: '0');
  PaymentAdjustmentKind _adjustmentKind = PaymentAdjustmentKind.discount;
  late List<int> _weekdays;
  bool _includeInstallment = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _weekdays = defaultInstallmentWeekdays(widget.defaultWeekdays);
  }

  @override
  void dispose() {
    _typeController.dispose();
    _descriptionController.dispose();
    _quantityController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  void _submit() {
    final type = _typeController.text.trim().toLowerCase();
    final typeError = validateCardTypeKey(
      type,
      occupiedTypes: widget.occupiedTypes,
    );
    if (typeError != null) {
      setState(() => _errorMessage = typeError);
      return;
    }
    final installments = <PaymentInstallmentAdmin>[];
    if (_includeInstallment) {
      final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;
      if (quantity <= 0) {
        setState(() => _errorMessage = 'Ingresá una cantidad de cuotas válida');
        return;
      }
      installments.add(
        PaymentInstallmentAdmin(
          quantity: quantity,
          discount: _adjustmentKind.applyTo(
            parseAbsolutePercent(_discountController.text) ?? 0,
          ),
          discountEnabledWeekdays: List<int>.from(_weekdays),
        ),
      );
    }
    Navigator.of(context).pop(
      _CreateCardDraft(
        type: type,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        installments: installments,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.credit_card,
        label: 'Nueva tarjeta',
      ),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMessage != null) ...[
              SettingsErrorBanner(message: _errorMessage!),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _typeController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              inputFormatters: _cardTypeInputFormatters,
              decoration: const InputDecoration(
                labelText: 'Tipo (visa, mastercard, amex…)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _includeInstallment,
              onChanged: (value) {
                setState(() => _includeInstallment = value ?? false);
              },
              title: const Text('Agregar una cuota'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (_includeInstallment) ...[
              TextField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Cuotas',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              PaymentAdjustmentPercentField(
                controller: _discountController,
                kind: _adjustmentKind,
                onKindChanged: (kind) {
                  setState(() => _adjustmentKind = kind);
                },
                percentLabel: 'Porcentaje',
              ),
              const SizedBox(height: 12),
              WeekdaySelector(
                selectedDays: _weekdays,
                onChanged: (days) => setState(() => _weekdays = days),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}

class _EditCardTypeDialog extends StatefulWidget {
  const _EditCardTypeDialog({
    required this.card,
    this.occupiedTypes = const {},
  });

  final PaymentCardTypeAdmin card;
  final Set<String> occupiedTypes;

  @override
  State<_EditCardTypeDialog> createState() => _EditCardTypeDialogState();
}

class _EditCardTypeDialogState extends State<_EditCardTypeDialog> {
  late final TextEditingController _typeController;
  late final TextEditingController _descriptionController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _typeController = TextEditingController(text: widget.card.type);
    _descriptionController = TextEditingController(
      text: widget.card.description ?? '',
    );
  }

  @override
  void dispose() {
    _typeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.credit_card,
        label: 'Editar tarjeta',
      ),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMessage != null) ...[
              SettingsErrorBanner(message: _errorMessage!),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _typeController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              inputFormatters: _cardTypeInputFormatters,
              decoration: const InputDecoration(
                labelText: 'Tipo',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final type = _typeController.text.trim().toLowerCase();
            final typeError = validateCardTypeKey(
              type,
              occupiedTypes: widget.occupiedTypes,
            );
            if (typeError != null) {
              setState(() => _errorMessage = typeError);
              return;
            }
            Navigator.of(context).pop(
              _EditCardDraft(
                type: type,
                description: _descriptionController.text.trim(),
              ),
            );
          },
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}

class _InstallmentFormDialog extends StatefulWidget {
  const _InstallmentFormDialog({
    this.installment,
    required this.defaultWeekdays,
    this.occupiedQuantities = const {},
  });

  final PaymentInstallmentAdmin? installment;
  final List<int> defaultWeekdays;
  final Set<int> occupiedQuantities;

  @override
  State<_InstallmentFormDialog> createState() => _InstallmentFormDialogState();
}

class _InstallmentFormDialogState extends State<_InstallmentFormDialog> {
  late final TextEditingController _quantityController;
  late final TextEditingController _discountController;
  late PaymentAdjustmentKind _adjustmentKind;
  late List<int> _weekdays;
  String? _errorMessage;

  bool get _isEdit => widget.installment != null;

  @override
  void initState() {
    super.initState();
    final signed = widget.installment?.discount ?? 0;
    _adjustmentKind = PaymentAdjustmentKindX.fromSigned(signed);
    _quantityController = TextEditingController(
      text: (widget.installment?.quantity ?? 1).toString(),
    );
    _discountController = TextEditingController(
      text: formatAbsolutePercent(signed),
    );
    _weekdays = resolvedInstallmentWeekdays(
      widget.installment?.discountEnabledWeekdays ??
          defaultInstallmentWeekdays(widget.defaultWeekdays),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  void _submit() {
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;
    if (quantity <= 0) {
      setState(() => _errorMessage = 'Ingresá una cantidad de cuotas válida');
      return;
    }
    if (widget.occupiedQuantities.contains(quantity)) {
      setState(
        () => _errorMessage = 'Esa cantidad de cuotas ya existe en la tarjeta',
      );
      return;
    }
    Navigator.of(context).pop(
      _InstallmentDraft(
        quantity: quantity,
        discount: _adjustmentKind.applyTo(
          parseAbsolutePercent(_discountController.text) ?? 0,
        ),
        weekdays: List<int>.from(_weekdays),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: _DialogTitle(
        icon: Icons.payments_outlined,
        label: _isEdit ? 'Editar cuota' : 'Nueva cuota',
      ),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMessage != null) ...[
              SettingsErrorBanner(message: _errorMessage!),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Cantidad de cuotas',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            PaymentAdjustmentPercentField(
              controller: _discountController,
              kind: _adjustmentKind,
              onKindChanged: (kind) {
                setState(() => _adjustmentKind = kind);
              },
              percentLabel: 'Porcentaje',
            ),
            const SizedBox(height: 12),
            WeekdaySelector(
              selectedDays: _weekdays,
              onChanged: (days) => setState(() => _weekdays = days),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _submit,
          child: Text(_isEdit ? 'Aplicar' : 'Agregar'),
        ),
      ],
    );
  }
}

Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );
}
