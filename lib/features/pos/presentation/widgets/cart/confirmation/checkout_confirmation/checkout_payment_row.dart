import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/extensions.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout_confirmation/checkout_confirmation_cubit.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/payment_methods/payment_methods_state.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/checkout_payment_details_form.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_method_details_controllers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/checkout_confirmation/payment_row_widget.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/confirmation/confirmation_helpers.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/cart/payment_method_dialogs.dart';

class CheckoutPaymentRow extends StatefulWidget {
  final int index;
  final PaymentMethod paymentMethod;
  final TextEditingController amountController;
  final FocusNode? amountFocusNode;
  final TextEditingController? receivedController;
  final PaymentMethodDetailsControllers detailsControllers;
  final double totalAmount;

  const CheckoutPaymentRow({
    super.key,
    required this.index,
    required this.paymentMethod,
    required this.amountController,
    this.amountFocusNode,
    this.receivedController,
    required this.detailsControllers,
    required this.totalAmount,
  });

  @override
  State<CheckoutPaymentRow> createState() => _CheckoutPaymentRowState();
}

class _CheckoutPaymentRowState extends State<CheckoutPaymentRow> {
  @override
  void initState() {
    super.initState();
    widget.amountFocusNode?.addListener(_onAmountFocusChange);
  }

  @override
  void didUpdateWidget(covariant CheckoutPaymentRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountFocusNode != widget.amountFocusNode) {
      oldWidget.amountFocusNode?.removeListener(_onAmountFocusChange);
      widget.amountFocusNode?.addListener(_onAmountFocusChange);
    }
  }

  @override
  void dispose() {
    widget.amountFocusNode?.removeListener(_onAmountFocusChange);
    super.dispose();
  }

  void _onAmountFocusChange() {
    if (widget.amountFocusNode?.hasFocus != false) return;
    if (!mounted) return;
    final parsed = widget.amountController.text.parseFormattedDouble();
    context.read<CheckoutConfirmationCubit>().updatePaymentCollectedAmount(
      widget.index,
      parsed ?? 0.0,
      widget.totalAmount,
      fillRemainingSlots: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pm = widget.paymentMethod;
    final confirmationCubit = context.read<CheckoutConfirmationCubit>();
    final selectedPayments = confirmationCubit.state.selectedPayments;
    final showDeleteButton = selectedPayments.length > 1;

    return PaymentRowWidget(
      paymentMethod: pm,
      amountController: widget.amountController,
      amountFocusNode: widget.amountFocusNode,
      icon: getPaymentMethodIcon(pm.description, pm.shortDescription),
      showDeleteButton: showDeleteButton,
      onChangeMethod: () => _onChangeMethod(context),
      onDelete: () {
        confirmationCubit.removePaymentMethod(widget.index, widget.totalAmount);
        final nextPayments = confirmationCubit.state.selectedPayments;
        if (nextPayments.length == 1) {
          context.read<PaymentMethodsBloc>().add(
            SelectPaymentMethodEvent(nextPayments[0]),
          );
        }
      },
      onCollectedChanged: (_) {
        // No tocar el cubit en cada tecla: evita rebuild/blur a medias y que
        // el saldo del siguiente medio se precargue con el total. El commit +
        // cadena de saldo corre solo al perder foco (_onAmountFocusChange).
      },
      detailsWidget: CheckoutPaymentDetailsForm(
        index: widget.index,
        paymentMethod: pm,
        controllers: widget.detailsControllers,
      ),
    );
  }

  void _onChangeMethod(BuildContext context) {
    final pmState = context.read<PaymentMethodsBloc>().state;
    if (pmState is! PaymentMethodsLoaded) return;

    // Evitar que un TextField con foco/remanente chico pise el monto al cerrar el diálogo.
    FocusManager.instance.primaryFocus?.unfocus();

    final confirmationCubit = context.read<CheckoutConfirmationCubit>();

    showChangePaymentMethodDialog(
      context: context,
      allMethods: pmState.paymentMethods
          .where((pm) => pm.isAvailableForCheckout)
          .toList(),
      selectedPayments: confirmationCubit.state.selectedPayments,
      replaceIndex: widget.index,
      getPaymentMethodIcon: getPaymentMethodIcon,
      onMethodSelected: (selected) {
        confirmationCubit.replacePaymentMethod(
          widget.index,
          selected,
          widget.totalAmount,
        );
      },
    );
  }
}
