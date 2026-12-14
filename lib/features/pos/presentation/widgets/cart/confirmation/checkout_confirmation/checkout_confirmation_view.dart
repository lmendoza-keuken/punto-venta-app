import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:punto_venta_app/core/constants/app_colors.dart';
import 'package:punto_venta_app/core/constants/app_dimensions.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_state.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/cash_payment_widget.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/payment_method_dialogs.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_method_details_controllers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/checkout_payment_row.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/checkout_payment_details_form.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/confirmation_helpers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/multiple_payments_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_allocation_summary_widget.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_allocation_warning.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_coverage_status_banner.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/single_payment_section.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_tax_breakdown.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout_confirmation/checkout_confirmation_cubit.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout_confirmation/checkout_confirmation_state.dart';

class CheckoutConfirmationView extends StatefulWidget {
  final double totalAmount;

  // Impuestos extra (IIBB, perc. IVA, imp. interno)
  final double iibbAmount;
  final double vatPerceptionAmount;
  final double internalTaxAmount;

  // Para el desglose de impuestos
  final double cartSubtotal;
  final double cartTotalIva;

  const CheckoutConfirmationView({
    super.key,
    required this.totalAmount,
    required this.iibbAmount,
    required this.vatPerceptionAmount,
    required this.internalTaxAmount,
    required this.cartSubtotal,
    required this.cartTotalIva,
  });

  @override
  State<CheckoutConfirmationView> createState() =>
      _CheckoutConfirmationViewState();
}

class _CheckoutConfirmationViewState extends State<CheckoutConfirmationView> {
  final List<TextEditingController> _amountControllers = [];
  final List<FocusNode> _amountFocusNodes = [];
  final List<TextEditingController> _receivedControllers = [];
  final List<PaymentMethodDetailsControllers> _detailsControllers = [];

  @override
  void initState() {
    super.initState();
    final cubit = context.read<CheckoutConfirmationCubit>();
    _syncControllersAndText(cubit.state.selectedPayments);
  }

  @override
  void didUpdateWidget(covariant CheckoutConfirmationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.totalAmount != oldWidget.totalAmount) {
      final cubit = context.read<CheckoutConfirmationCubit>();
      _syncControllersAndText(cubit.state.selectedPayments);
    }
  }

  @override
  void dispose() {
    for (final controller in _amountControllers) {
      controller.dispose();
    }
    for (final focusNode in _amountFocusNodes) {
      focusNode.dispose();
    }
    for (final controller in _receivedControllers) {
      controller.dispose();
    }
    for (final controller in _detailsControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncControllersAndText(List<PaymentMethod> payments) {
    final formatter = NumberFormat('#,##0.00', 'es_AR');

    // 1. Sync length of amountControllers — muestran monto cobrado (ajustado).
    while (_amountControllers.length < payments.length) {
      final pm = payments[_amountControllers.length];
      final isCash =
          pm.description.toLowerCase().contains('efectivo') ||
          pm.shortDescription.toLowerCase().contains('efectivo');
      final adjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        pm.amount ?? 0.0,
        pm.effectiveDiscount(),
      );
      final display = isCash ? (pm.receivedAmount ?? adjusted) : adjusted;
      _amountControllers.add(
        TextEditingController(text: formatter.format(display)),
      );
    }
    while (_amountControllers.length > payments.length) {
      _amountControllers.last.dispose();
      _amountControllers.removeLast();
    }
    // Focus nodes must always match amount controllers (hot reload / race safe).
    while (_amountFocusNodes.length < _amountControllers.length) {
      _amountFocusNodes.add(FocusNode());
    }
    while (_amountFocusNodes.length > _amountControllers.length) {
      _amountFocusNodes.last.dispose();
      _amountFocusNodes.removeLast();
    }

    // 2. receivedControllers (legado / sync auxiliar)
    while (_receivedControllers.length < payments.length) {
      _receivedControllers.add(TextEditingController());
    }
    while (_receivedControllers.length > payments.length) {
      _receivedControllers.last.dispose();
      _receivedControllers.removeLast();
    }

    // 3. Sync length of detailsControllers
    while (_detailsControllers.length < payments.length) {
      _detailsControllers.add(PaymentMethodDetailsControllers());
    }
    while (_detailsControllers.length > payments.length) {
      _detailsControllers.last.dispose();
      _detailsControllers.removeLast();
    }

    // 4. Update text from model — never while the cashier is typing that field.
    for (int i = 0; i < payments.length; i++) {
      final pm = payments[i];

      final isCash =
          pm.description.toLowerCase().contains('efectivo') ||
          pm.shortDescription.toLowerCase().contains('efectivo');

      final adjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        pm.amount ?? 0.0,
        pm.effectiveDiscount(),
      );
      // Input único = cobrado: efectivo usa recibido; resto el ajustado.
      final double modelCollected = isCash
          ? (pm.receivedAmount ?? adjusted)
          : adjusted;
      final String controllerText = _amountControllers[i].text;
      final double? parsedAmount = controllerText.parseFormattedDouble();
      final bool isEditing = _amountFocusNodes[i].hasFocus;
      final bool amountsDiffer =
          parsedAmount == null || (parsedAmount - modelCollected).abs() > 0.009;

      if (isEditing) {
        // No pisar el input con foco (si no, al bajar 31.000 → 30.000 vuelve).
      } else if (controllerText.isEmpty && modelCollected == 0.0) {
        // No sobrescribir si el usuario borró todo
      } else if (amountsDiffer) {
        final formatted = formatter.format(modelCollected);
        _amountControllers[i].value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }

      // Sync details controllers
      final details = pm.details ?? const PaymentMethodDetails();
      if (_detailsControllers[i].accountOwner.text !=
          (details.accountOwner ?? '')) {
        _detailsControllers[i].accountOwner.text = details.accountOwner ?? '';
      }
      if (_detailsControllers[i].bankId.text != (details.bankId ?? '')) {
        _detailsControllers[i].bankId.text = details.bankId ?? '';
      }
      if (_detailsControllers[i].checkNumber.text !=
          (details.checkNumber ?? '')) {
        _detailsControllers[i].checkNumber.text = details.checkNumber ?? '';
      }
      if (_detailsControllers[i].transferId.text !=
          (details.transferId ?? '')) {
        _detailsControllers[i].transferId.text = details.transferId ?? '';
      }
      if (_detailsControllers[i].verificationId.text !=
          (details.verificationId ?? '')) {
        _detailsControllers[i].verificationId.text =
            details.verificationId ?? '';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PaymentMethodsBloc, PaymentMethodsState>(
          listener: (context, pmState) {
            if (pmState is PaymentMethodsLoaded) {
              final selected = pmState.selectedPaymentMethod;
              if (selected != null) {
                context
                    .read<CheckoutConfirmationCubit>()
                    .selectSinglePaymentMethod(selected, widget.totalAmount);
              }
            }
          },
        ),
        BlocListener<CheckoutConfirmationCubit, CheckoutConfirmationState>(
          listenWhen: (previous, current) =>
              previous.selectedPayments != current.selectedPayments,
          listener: (context, state) {
            _syncControllersAndText(state.selectedPayments);
          },
        ),
      ],
      child: BlocBuilder<CheckoutConfirmationCubit, CheckoutConfirmationState>(
        builder: (context, confirmationState) {
          final selectedPayments = confirmationState.selectedPayments;
          // Listener may run after this build; grow lists first to avoid RangeError.
          if (_amountControllers.length != selectedPayments.length ||
              _amountFocusNodes.length != selectedPayments.length ||
              _detailsControllers.length != selectedPayments.length ||
              _receivedControllers.length != selectedPayments.length) {
            _syncControllersAndText(selectedPayments);
          }
          final totalAllocated = confirmationState.totalAllocated;
          final change = confirmationState.change;
          final adjustedTotal = confirmationState.adjustedTotal > 0
              ? confirmationState.adjustedTotal
              : widget.totalAmount;
          final netAdjustment = confirmationState.netAdjustment;
          final hasPaymentAdj = netAdjustment != 0;

          bool isCashMethod(PaymentMethod pm) =>
              pm.description.toLowerCase().contains('efectivo') ||
              pm.shortDescription.toLowerCase().contains('efectivo');

          void commitAmountFieldsFromControllers() {
            final cubit = context.read<CheckoutConfirmationCubit>();
            final payments = cubit.state.selectedPayments;
            // Efectivo único: CashPaymentWidget ya guardó receivedAmount.
            if (payments.length == 1 && isCashMethod(payments.first)) {
              return;
            }
            for (
              var i = 0;
              i < payments.length && i < _amountControllers.length;
              i++
            ) {
              final parsed = _amountControllers[i].text.parseFormattedDouble();
              if (parsed == null) continue;
              cubit.updatePaymentCollectedAmount(i, parsed, widget.totalAmount);
            }
          }

          void onAddMethod(List<PaymentMethod> paymentMethods) {
            void runAdd() {
              if (!mounted) return;
              commitAmountFieldsFromControllers();
              final cubit = context.read<CheckoutConfirmationCubit>();
              handleAddPaymentMethodPressed(
                context: context,
                allMethods: paymentMethods,
                selectedPayments: cubit.state.selectedPayments,
                totalAmount: widget.totalAmount,
                totalAllocated: cubit.state.totalAllocated,
                getPaymentMethodIcon: getPaymentMethodIcon,
                onMethodAdded: (pm, defaultAmount) {
                  cubit.addPaymentMethod(pm, defaultAmount, widget.totalAmount);
                  // Foco en el método nuevo (el saldo precargado).
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted || _amountFocusNodes.isEmpty) return;
                    final last = _amountFocusNodes.length - 1;
                    if (last < 0) return;
                    _amountFocusNodes[last].requestFocus();
                  });
                },
              );
            }

            // Salir del input actual para no perder el monto parcial tipeado.
            final primary = FocusManager.instance.primaryFocus;
            if (primary != null && primary.hasFocus) {
              primary.unfocus();
              WidgetsBinding.instance.addPostFrameCallback((_) => runAdd());
            } else {
              runAdd();
            }
          }

          // Bases deben cubrir Total venta. Un solo medio parcial no cuenta
          // como completo (si no, el faltante se etiqueta como "Descuento").
          final allocationComplete =
              double.parse(totalAllocated.toStringAsFixed(2)) ==
              double.parse(widget.totalAmount.toStringAsFixed(2));
          final showNetAdjustmentLabel = hasPaymentAdj && allocationComplete;

          // Con 1 medio, Total a cobrar = venta completa con % de ese medio
          // (como en efectivo), aunque el monto tipeado sea parcial.
          final displayAdjustedTotal = selectedPayments.length == 1
              ? ApplyPaymentMethodDiscountUseCase.applyToAmount(
                  widget.totalAmount,
                  selectedPayments.first.effectiveDiscount(),
                )
              : adjustedTotal;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total venta:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.paddingS),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.totalAmount.formatToCurrency(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                      fontSize: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Métodos de Pago',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              BlocBuilder<PaymentMethodsBloc, PaymentMethodsState>(
                builder: (context, pmState) {
                  if (pmState is PaymentMethodsLoading) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (pmState is PaymentMethodsError) {
                    return Container(
                      padding: const EdgeInsets.all(AppDimensions.paddingM),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 20,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Error al cargar métodos de pago: ${pmState.message}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (pmState is PaymentMethodsLoaded) {
                    final paymentMethods = pmState.paymentMethods
                        .where((pm) => pm.isAvailableForCheckout)
                        .toList();
                    final selected = pmState.selectedPaymentMethod;

                    if (paymentMethods.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(AppDimensions.paddingM),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.warning,
                              size: 20,
                              color: AppColors.warning,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No hay métodos de pago disponibles',
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (selectedPayments.length > 1) {
                      return MultiplePaymentsSection(
                        paymentRows: List.generate(selectedPayments.length, (
                          index,
                        ) {
                          final pm = selectedPayments[index];
                          final isCash = isCashMethod(pm);
                          return CheckoutPaymentRow(
                            index: index,
                            paymentMethod: pm,
                            amountController: _amountControllers[index],
                            amountFocusNode: _amountFocusNodes[index],
                            receivedController: isCash
                                ? _receivedControllers[index]
                                : null,
                            detailsControllers: _detailsControllers[index],
                            totalAmount: widget.totalAmount,
                          );
                        }),
                        onAddMethodPressed: () => onAddMethod(paymentMethods),
                      );
                    }

                    final singlePayment = selectedPayments.isNotEmpty
                        ? selectedPayments.first
                        : selected;
                    final isCash =
                        singlePayment != null && isCashMethod(singlePayment);
                    // Paga con = Total a cobrar (ajustado), no Total venta.
                    final initialReceived =
                        singlePayment?.receivedAmount ?? displayAdjustedTotal;
                    final discountAmount =
                        (singlePayment?.effectiveDiscount() ?? 0) > 0
                        ? double.parse(
                            (widget.totalAmount - displayAdjustedTotal)
                                .toStringAsFixed(2),
                          )
                        : null;

                    // Monto parcial en no-efectivo (antes de agregar otro).
                    Widget? singleCollectedField;
                    if (!isCash &&
                        selectedPayments.isNotEmpty &&
                        _amountControllers.isNotEmpty) {
                      final pm = selectedPayments.first;
                      final baseAmount = pm.amount ?? widget.totalAmount;
                      final currentCollected =
                          ApplyPaymentMethodDiscountUseCase.applyToAmount(
                            baseAmount,
                            pm.effectiveDiscount(),
                          );
                      final expectedCollected =
                          ApplyPaymentMethodDiscountUseCase.applyToAmount(
                            widget.totalAmount,
                            pm.effectiveDiscount(),
                          );
                      singleCollectedField = Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _amountControllers[0],
                              focusNode: _amountFocusNodes[0],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [CurrencyInputFormatter()],
                              decoration: InputDecoration(
                                labelText: 'Monto a cobrar',
                                prefixText: '\$ ',
                                border: const OutlineInputBorder(),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                helperText:
                                    'Porción venta ${baseAmount.formatToCurrency()} '
                                    'con % del medio. Podés cobrar solo una parte '
                                    'y agregar otro medio.',
                              ),
                              onChanged: (val) {
                                final parsed = val.parseFormattedDouble();
                                if (parsed != null) {
                                  context
                                      .read<CheckoutConfirmationCubit>()
                                      .updatePaymentCollectedAmount(
                                        0,
                                        parsed,
                                        widget.totalAmount,
                                      );
                                }
                                setState(() {});
                              },
                              onEditingComplete: () {
                                FocusScope.of(context).unfocus();
                              },
                            ),
                            const SizedBox(height: 12),
                            PaymentCoverageStatusBanner(
                              expectedAmount: expectedCollected,
                              enteredAmount:
                                  _amountControllers[0].text
                                      .parseFormattedDouble() ??
                                  currentCollected,
                            ),
                          ],
                        ),
                      );
                    }

                    return SinglePaymentSection(
                      selectedPayment: singlePayment,
                      onSelectorTap: () => showPaymentMethodsSelectorDialog(
                        context: context,
                        paymentMethods: paymentMethods,
                        selectedPaymentMethod: selected,
                        getPaymentMethodIcon: getPaymentMethodIcon,
                        onSelected: (pm) {
                          context.read<PaymentMethodsBloc>().add(
                            SelectPaymentMethodEvent(pm),
                          );
                        },
                      ),
                      detailsWidget: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (selectedPayments.isNotEmpty)
                            CheckoutPaymentDetailsForm(
                              index: 0,
                              paymentMethod: selectedPayments[0],
                              controllers: _detailsControllers[0],
                            ),
                          if (isCash) ...[
                            CashPaymentWidget(
                              key: ValueKey('cash-${singlePayment?.id}'),
                              totalAmount: displayAdjustedTotal,
                              initialReceivedAmount: initialReceived,
                              paymentMethodDiscountAmount: discountAmount,
                              onAmountChanged: (amount) {
                                context
                                    .read<CheckoutConfirmationCubit>()
                                    .updatePaymentReceivedAmount(
                                      0,
                                      amount,
                                      widget.totalAmount,
                                    );
                              },
                              onChangeCalculated: (_) {},
                            ),
                          ] else if (singleCollectedField != null) ...[
                            singleCollectedField,
                          ],
                        ],
                      ),
                      onAddMethodPressed: () => onAddMethod(paymentMethods),
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Total a cobrar:',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimensions.paddingS),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    displayAdjustedTotal.formatToCurrency(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                      fontSize: 36,
                    ),
                  ),
                ),
              ),
              if (showNetAdjustmentLabel) ...[
                const SizedBox(height: 4),
                Text(
                  netAdjustment > 0
                      ? 'Recargo medios de pago: ${netAdjustment.formatToCurrency()}'
                      : 'Descuento medios de pago: ${(-netAdjustment).formatToCurrency()}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (selectedPayments.length > 1) ...[
                const SizedBox(height: 16),
                PaymentAllocationSummaryWidget(
                  totalAmount: widget.totalAmount,
                  totalAllocated: totalAllocated,
                  change: confirmationState.allocationExcessIsCashChange
                      ? ApplyPaymentMethodDiscountUseCase.round2(
                          totalAllocated - widget.totalAmount,
                        )
                      : change,
                ),
                if (double.parse(totalAllocated.toStringAsFixed(2)) !=
                    double.parse(widget.totalAmount.toStringAsFixed(2))) ...[
                  const SizedBox(height: 12),
                  PaymentAllocationWarning(
                    totalAmount: widget.totalAmount,
                    totalAllocated: totalAllocated,
                    cashReceivedAmount: confirmationState.cashReceivedAmount,
                  ),
                ],
              ],
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 24),
              if (widget.iibbAmount > 0 ||
                  widget.vatPerceptionAmount > 0 ||
                  widget.internalTaxAmount > 0)
                PaymentTaxBreakdown(
                  cartSubtotal: widget.cartSubtotal,
                  cartTotalIva: widget.cartTotalIva,
                  iibbAmount: widget.iibbAmount,
                  vatPerceptionAmount: widget.vatPerceptionAmount,
                  internalTaxAmount: widget.internalTaxAmount,
                ),
            ],
          );
        },
      ),
    );
  }
}
