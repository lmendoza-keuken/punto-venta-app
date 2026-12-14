import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/confirm_sale_flow_logger.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_item.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_log_entry.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_return_reasons_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_dispose_reasons_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/calculate_order_taxes_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/run_payment_method_cycle_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cart/cart_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/cart/cart_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_bloc.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/clients/clients_state.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/checkout/checkout_event.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/ui/ui_state.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_branches_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_pdv_config_usecase.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/data/datasources/pdv_local_datasource.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

import 'checkout_confirmation_state.dart';

class CheckoutConfirmationCubit extends Cubit<CheckoutConfirmationState> {
  final FetchReturnReasonsUsecase fetchReturnReasonsUsecase;
  final FetchDisposeReasonsUsecase fetchDisposeReasonsUsecase;
  final CalculateOrderTaxesUseCase calculateOrderTaxesUseCase;
  final CartBloc cartBloc;
  final ClientsBloc clientsBloc;

  late final StreamSubscription _cartSubscription;
  late final StreamSubscription _clientsSubscription;

  List<Branch> _allBranches = [];
  PaymentMethodsConfig? _paymentMethodsConfig;
  PdvConfig? _pdvConfig;
  CartMode _cartMode = CartMode.sale;

  PaymentAdjustmentDisplayLocalDataSource get _adjustmentPrefs =>
      di.sl<PaymentAdjustmentDisplayLocalDataSource>();

  /// Adjunta modo ticket: catálogo, luego config v2, luego local.
  /// `%` y días quedan los del catálogo.
  PaymentMethod _hydrateAdjustmentPrefs(PaymentMethod pm) {
    if (pm.adjustmentDisplayMode != null) {
      return _adjustmentPrefs.hydrate(pm);
    }
    PaymentAdjustmentDisplayMode? fromConfig;
    final items = _paymentMethodsConfig?.paymentMethodsConfig;
    if (items != null) {
      for (final item in items) {
        if (item.paymentMethodId == pm.id) {
          fromConfig = item.discountMode;
          break;
        }
      }
    }
    final stamped = fromConfig == null
        ? pm
        : pm.copyWith(adjustmentDisplayMode: fromConfig);
    return _adjustmentPrefs.hydrate(stamped);
  }

  List<PaymentMethod> _hydratePayments(List<PaymentMethod> payments) =>
      payments.map(_hydrateAdjustmentPrefs).toList(growable: false);

  CheckoutConfirmationCubit({
    required this.fetchReturnReasonsUsecase,
    required this.fetchDisposeReasonsUsecase,
    required this.calculateOrderTaxesUseCase,
    required this.cartBloc,
    required this.clientsBloc,
  }) : super(const CheckoutConfirmationState()) {
    _cartSubscription = cartBloc.stream.listen((cartState) {
      _calculateTaxes(cartState, clientsBloc.state);
    });

    _clientsSubscription = clientsBloc.stream.listen((clientsState) {
      _calculateTaxes(cartBloc.state, clientsState);
    });
  }

  Future<void> load(
    PaymentMethod? defaultPaymentMethod, {
    CartMode cartMode = CartMode.sale,
  }) async {
    _cartMode = cartMode;
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      if (cartMode == CartMode.returnMode) {
        final reasons = await fetchReturnReasonsUsecase();
        emit(
          state.copyWith(
            returnReasons: reasons,
            selectedReturnReasonId: reasons.isNotEmpty
                ? reasons.first.id
                : null,
          ),
        );
      } else if (cartMode == CartMode.disposeMode) {
        final reasons = await fetchDisposeReasonsUsecase();
        emit(
          state.copyWith(
            disposeReasons: reasons,
            selectedDisposeReasonId: reasons.isNotEmpty
                ? reasons.first.id
                : null,
          ),
        );
      }

      _allBranches = await di.sl<FetchBranchesUsecase>()();
      _paymentMethodsConfig = await di.sl<FetchPaymentMethodsConfigUsecase>()();
      try {
        _pdvConfig = await di.sl<FetchPdvConfigUsecase>()();
      } catch (_) {
        _pdvConfig = await di.sl<PdvLocalDataSource>().getPdvConfig();
      }

      await _calculateTaxes(
        cartBloc.state,
        clientsBloc.state,
        defaultPaymentMethod: defaultPaymentMethod,
      );
      _updateActiveBranch();
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  void selectReturnReason(int reasonId) {
    emit(state.copyWith(selectedReturnReasonId: reasonId));
  }

  void selectDisposeReason(int reasonId) {
    emit(state.copyWith(selectedDisposeReasonId: reasonId));
  }

  void initializePayments(
    PaymentMethod? defaultPaymentMethod,
    double totalAmount,
  ) {
    if (state.selectedPayments.isNotEmpty) return;
    if (defaultPaymentMethod != null) {
      final payments = [
        _hydrateAdjustmentPrefs(
          defaultPaymentMethod.copyWith(amount: totalAmount),
        ),
      ];
      final derived = _derivePaymentTotals(
        payments,
        totalAmount,
        presetCashReceived: true,
        source: 'initializePayments',
      );
      emit(
        state.copyWith(
          selectedPayments: derived.payments,
          receivedAmount: derived.totalReceived,
          change: derived.change,
          adjustedTotal: derived.adjustedTotal,
          netAdjustment: derived.netAdjustment,
        ),
      );
      _updateActiveBranch();
    }
  }

  void selectSinglePaymentMethod(PaymentMethod method, double totalAmount) {
    final current = state.selectedPayments.length == 1
        ? state.selectedPayments.first
        : null;
    final sameIdDifferentCard =
        current != null &&
        current.id == method.id &&
        (current.selectedCardType?.type != method.selectedCardType?.type ||
            current.selectedInstallment?.quantity !=
                method.selectedInstallment?.quantity);

    if (state.selectedPayments.isEmpty ||
        (current != null && current.id != method.id) ||
        sameIdDifferentCard) {
      final payments = [
        _hydrateAdjustmentPrefs(method.copyWith(amount: totalAmount)),
      ];
      final derived = _derivePaymentTotals(
        payments,
        totalAmount,
        presetCashReceived: true,
        source: 'selectSinglePaymentMethod',
      );
      emit(
        state.copyWith(
          selectedPayments: derived.payments,
          receivedAmount: derived.totalReceived,
          change: derived.change,
          adjustedTotal: derived.adjustedTotal,
          netAdjustment: derived.netAdjustment,
          // Al cambiar de método de pago único, forzamos a recalcular la sucursal por defecto
          resetActiveBranch: true,
        ),
      );
      _updateActiveBranch();
    }
  }

  void addPaymentMethod(
    PaymentMethod method,
    double defaultAmount,
    double totalAmount,
  ) {
    final updated = List<PaymentMethod>.from(state.selectedPayments);
    assert(defaultAmount >= 0);

    // Un solo medio con cobrado parcial (Paga con / Monto a cobrar < total):
    // fijar su base y dejar el saldo al método nuevo. Así el monto persiste.
    if (updated.length == 1) {
      final first = updated[0];
      final saleTotal = ApplyPaymentMethodDiscountUseCase.round2(totalAmount);
      final fullAdjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        saleTotal,
        first.effectiveDiscount(),
      );
      final isCash = _isCashMethod(first);
      final double collected;
      if (isCash) {
        collected = first.receivedAmount ?? fullAdjusted;
      } else {
        collected = ApplyPaymentMethodDiscountUseCase.applyToAmount(
          first.amount ?? saleTotal,
          first.effectiveDiscount(),
        );
      }
      final isPartial = collected < fullAdjusted - 0.009;
      if (isPartial && collected > 0.009) {
        final firstBase = ApplyPaymentMethodDiscountUseCase.baseFromAdjusted(
          collected,
          first.effectiveDiscount(),
        );
        final clamped = firstBase > saleTotal ? saleTotal : firstBase;
        updated[0] = first.copyWith(
          amount: clamped,
          receivedAmount: isCash ? collected : null,
          clearReceivedAmount: !isCash,
        );
      }
    }

    final allocated = updated.fold<double>(
      0.0,
      (sum, pm) => sum + (pm.amount ?? 0.0),
    );
    final remaining = ApplyPaymentMethodDiscountUseCase.round2(
      totalAmount - allocated,
    );
    final preloadAmount = remaining > 0 ? remaining : 0.0;
    updated.add(
      _hydrateAdjustmentPrefs(method.copyWith(amount: preloadAmount)),
    );

    // No re-presetear "Paga con" de medios que ya tenían recibido editado.
    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: false,
      source: 'addPaymentMethod',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
    _updateActiveBranch();
  }

  void removePaymentMethod(int index, double totalAmount) {
    if (index >= state.selectedPayments.length) return;
    final updated = List<PaymentMethod>.from(state.selectedPayments);
    updated.removeAt(index);

    // Igual que se conserva el último medio: conservar su monto cobrado.
    // No resetear a Total venta (eso borraba el Paga con / parcial).
    if (updated.length == 1) {
      final last = updated[0];
      final lastAdjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        last.amount ?? 0.0,
        last.effectiveDiscount(),
      );
      if (_isCashMethod(last)) {
        final keptReceived = last.receivedAmount ?? lastAdjusted;
        updated[0] = last.copyWith(
          // Efectivo único: la base del ciclo es el Total venta; el input es
          // receivedAmount (Paga con).
          amount: totalAmount,
          receivedAmount: keptReceived,
        );
      }
      // No-efectivo: se deja `amount` tal cual (parcial o completo).
    }

    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: false,
      source: 'removePaymentMethod',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
        // Si volvemos a un único método de pago, forzamos a recalcular la sucursal por defecto
        resetActiveBranch: updated.length == 1,
      ),
    );
    _updateActiveBranch();
  }

  /// Cambia el medio en [index].
  /// Precarga la base como al agregar: `Total venta − Σ bases de los demás`.
  /// Así cheque → tarjeta no arrastra el ajustado viejo (que con otro %
  /// achicaba la porción y dejaba pendiente).
  void replacePaymentMethod(
    int index,
    PaymentMethod method,
    double totalAmount,
  ) {
    if (index >= state.selectedPayments.length) return;
    final current = state.selectedPayments[index];
    final sameCardSelection =
        current.selectedCardType?.type == method.selectedCardType?.type &&
        current.selectedInstallment?.quantity ==
            method.selectedInstallment?.quantity;
    if (current.id == method.id && sameCardSelection) {
      return;
    }

    final sameMethod = current.id == method.id;
    var othersBase = 0.0;
    for (var i = 0; i < state.selectedPayments.length; i++) {
      if (i == index) continue;
      othersBase += state.selectedPayments[i].amount ?? 0.0;
    }
    final remaining = ApplyPaymentMethodDiscountUseCase.round2(
      totalAmount - othersBase,
    );
    final preloadBase = remaining > 0 ? remaining : 0.0;

    final updated = List<PaymentMethod>.from(state.selectedPayments);
    updated[index] = sameMethod
        ? method.copyWith(
            amount: current.amount,
            receivedAmount: current.receivedAmount,
            details: current.details ?? method.details,
          )
        : method.copyWith(amount: preloadBase, clearReceivedAmount: true);

    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: !sameMethod,
      source: 'replacePaymentMethod',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
    _updateActiveBranch();
  }

  /// UI multi: el input es el **monto cobrado** (ajustado).
  /// Se invierte a base (`baseFromAdjusted`) **solo** en este método;
  /// no redistribuye los demás (flujo por saldo / pendiente).
  ///
  /// Efectivo: si [collectedAmount] > ajustado de la base actual, solo
  /// actualiza "Paga con" (vuelto).
  ///
  /// [fillRemainingSlots]: true al perder foco. Cadena de saldo:
  /// `saldo = Total venta − Σ bases[0..index]` → se escribe en el **siguiente**
  /// medio (index+1). Si ese tampoco se usa entero y hay un 3º, al blur del 2º
  /// el saldo pasa al 3º, etc.
  ///
  /// Solo llamar con fill en blur (nunca por tecla): si no, el primer dígito
  /// de 20000 (0,02) deja casi todo el total en el medio siguiente.
  void updatePaymentCollectedAmount(
    int index,
    double collectedAmount,
    double totalAmount, {
    bool fillRemainingSlots = false,
  }) {
    if (index >= state.selectedPayments.length) return;

    final updated = List<PaymentMethod>.from(state.selectedPayments);
    final pm = updated[index];
    final isCash = _isCashMethod(pm);
    final collected = collectedAmount < 0 ? 0.0 : collectedAmount;
    final currentBase = pm.amount ?? 0.0;
    final currentAdjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
      currentBase,
      pm.effectiveDiscount(),
    );

    // Evita glitch de miles (38.244 → 38,24 / 39.896 → 39,89) por parseo.
    if (currentAdjusted > 100 &&
        collected > 0.009 &&
        collected < currentAdjusted / 50 &&
        (collected * 1000 - currentAdjusted).abs() < currentAdjusted * 0.05) {
      return;
    }

    // Efectivo multi: monto mayor al a pagar → solo recibido / vuelto.
    // (No reescribe el saldo de los siguientes medios.)
    if (isCash &&
        updated.length > 1 &&
        currentBase > 0 &&
        collected > currentAdjusted + 0.009) {
      updatePaymentReceivedAmount(index, collected, totalAmount);
      return;
    }

    final base = ApplyPaymentMethodDiscountUseCase.baseFromAdjusted(
      collected,
      pm.effectiveDiscount(),
    );
    updated[index] = pm.copyWith(
      amount: base,
      receivedAmount: isCash ? collected : null,
      clearReceivedAmount: !isCash,
    );

    if (updated.length == 1 && isCash) {
      // Un solo medio efectivo: la base es siempre el Total venta.
      updated[0] = updated[0].copyWith(amount: totalAmount);
    }

    if (fillRemainingSlots &&
        updated.length > 1 &&
        index + 1 < updated.length) {
      var sumThrough = 0.0;
      for (var j = 0; j <= index; j++) {
        sumThrough += updated[j].amount ?? 0.0;
      }
      final remaining = ApplyPaymentMethodDiscountUseCase.round2(
        totalAmount - sumThrough,
      );
      // Siguiente medio = saldo. Los posteriores quedan en 0 (pendiente /
      // precarga al agregar o al blur del siguiente).
      updated[index + 1] = updated[index + 1].copyWith(
        amount: remaining > 0 ? remaining : 0.0,
        clearReceivedAmount: true,
      );
      for (var j = index + 2; j < updated.length; j++) {
        updated[j] = updated[j].copyWith(
          amount: 0.0,
          clearReceivedAmount: true,
        );
      }
    }

    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: true,
      source: fillRemainingSlots
          ? 'updatePaymentCollectedAmount+saldo'
          : 'updatePaymentCollectedAmount',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
  }

  /// Compat: trata [amount] como porción base (legado / tests).
  /// Solo actualiza el índice editado; no redistribuye.
  void updatePaymentAmount(int index, double amount, double totalAmount) {
    if (index >= state.selectedPayments.length) return;

    final updated = List<PaymentMethod>.from(state.selectedPayments);
    final clamped = amount < 0 ? 0.0 : amount;
    updated[index] = updated[index].copyWith(amount: clamped);

    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: true,
      source: 'updatePaymentAmount',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
  }

  void updatePaymentReceivedAmount(
    int index,
    double? receivedAmount,
    double totalAmount,
  ) {
    if (index >= state.selectedPayments.length) return;
    final updated = List<PaymentMethod>.from(state.selectedPayments);
    final pm = updated[index];
    final isCash = _isCashMethod(pm);

    // Efectivo único: amount siempre es el Total venta; "Paga con" es independiente.
    final double? newAmount = isCash && updated.length == 1
        ? totalAmount
        : pm.amount;

    updated[index] = updated[index].copyWith(
      amount: newAmount,
      receivedAmount: receivedAmount,
      clearReceivedAmount: receivedAmount == null,
    );

    // Respetar el Paga con editado: no re-presetear efectivo.
    final derived = _derivePaymentTotals(
      updated,
      totalAmount,
      presetCashReceived: false,
      source: 'updatePaymentReceivedAmount',
    );
    emit(
      state.copyWith(
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
  }

  void updatePaymentDetails(int index, PaymentMethodDetails details) {
    if (index >= state.selectedPayments.length) return;
    final updated = List<PaymentMethod>.from(state.selectedPayments);
    updated[index] = updated[index].copyWith(details: details);

    emit(state.copyWith(selectedPayments: updated));
  }

  bool _isCashMethod(PaymentMethod pm) =>
      RunPaymentMethodCycleUseCase.isCashMethod(pm);

  /// Corre el ciclo por método (1 o N) y agrega totales / vuelto.
  ///
  /// Rehidrata el modo de ticket desde config v2; el % y los días salen del catálogo.
  PaymentMethodsCycleBatchResult _derivePaymentTotals(
    List<PaymentMethod> payments,
    double baseTotal, {
    bool presetCashReceived = false,
    String? source,
  }) {
    return const RunPaymentMethodCycleUseCase()(
      payments: _hydratePayments(payments),
      saleBaseTotal: baseTotal,
      presetCashReceived: presetCashReceived,
      source: source,
    );
  }

  Future<void> _calculateTaxes(
    CartState cartState,
    ClientsState clientsState, {
    PaymentMethod? defaultPaymentMethod,
  }) async {
    if (cartState is! CartLoaded) {
      emit(
        state.copyWith(
          isLoading: false,
          iibbAmount: 0.0,
          vatPerceptionAmount: 0.0,
          internalTaxAmount: 0.0,
          totalAmount: 0.0,
          adjustedTotal: 0.0,
          netAdjustment: 0.0,
        ),
      );
      return;
    }

    final cartLoaded = cartState;
    final selectedClient = clientsState is ClientsLoaded
        ? clientsState.selectedClient
        : null;

    final taxResult = await calculateOrderTaxesUseCase(
      items: cartLoaded.items,
      subtotal: cartLoaded.subtotal,
      totalIva: cartLoaded.totalIva,
      client: selectedClient,
    );

    List<PaymentMethod> updatedPayments = List<PaymentMethod>.from(
      state.selectedPayments,
    );
    if (updatedPayments.isEmpty && defaultPaymentMethod != null) {
      updatedPayments = [
        _hydrateAdjustmentPrefs(
          defaultPaymentMethod.copyWith(amount: taxResult.totalAmount),
        ),
      ];
    } else if (updatedPayments.length == 1) {
      updatedPayments[0] = updatedPayments[0].copyWith(
        amount: taxResult.totalAmount,
      );
    }

    final needsCashPreset = updatedPayments.any(
      (pm) => _isCashMethod(pm) && pm.receivedAmount == null,
    );
    final derived = _derivePaymentTotals(
      updatedPayments,
      taxResult.totalAmount,
      presetCashReceived: needsCashPreset,
      source: 'calculateTaxes',
    );

    emit(
      state.copyWith(
        isLoading: false,
        iibbAmount: taxResult.iibbAmount,
        vatPerceptionAmount: taxResult.vatPerceptionAmount,
        internalTaxAmount: taxResult.internalTaxAmount,
        totalAmount: taxResult.totalAmount,
        selectedPayments: derived.payments,
        receivedAmount: derived.totalReceived,
        change: derived.change,
        adjustedTotal: derived.adjustedTotal,
        netAdjustment: derived.netAdjustment,
      ),
    );
    _updateActiveBranch();
  }

  ProcessSale buildProcessSaleEvent({PaymentMethod? fallbackPaymentMethod}) {
    ConfirmSaleFlowLog.step('map_process_sale_event_start');
    final cartState = cartBloc.state;
    final clientsState = clientsBloc.state;

    final items = cartState is CartLoaded
        ? cartState.items
        : const <CartItem>[];
    final logItems = cartState is CartLoaded
        ? cartState.log
        : const <CartLogEntry>[];
    final total = cartState is CartLoaded ? cartState.total : 0.0;
    final totalIva = cartState is CartLoaded ? cartState.totalIva : 0.0;
    final subtotal = cartState is CartLoaded ? cartState.subtotal : 0.0;

    final selectedClient = clientsState is ClientsLoaded
        ? clientsState.selectedClient
        : null;

    final payments = state.selectedPayments.isNotEmpty
        ? state.selectedPayments
        : (fallbackPaymentMethod != null ? [fallbackPaymentMethod] : null);

    final paymentsWithModes = payments == null
        ? null
        : _hydratePayments(payments);

    final derived = _derivePaymentTotals(
      paymentsWithModes ?? const <PaymentMethod>[],
      state.totalAmount,
      source: 'buildProcessSaleEvent',
    );
    final adjustedPayments = paymentsWithModes == null
        ? null
        : const ApplyPaymentMethodDiscountUseCase().toAdjustedPaymentMethods(
            derived.adjustment,
          );

    final event = ProcessSale(
      items: items,
      logItems: logItems,
      total: total,
      totalIva: totalIva,
      subtotal: subtotal,
      client: selectedClient,
      paymentMethod: adjustedPayments?.isNotEmpty == true
          ? adjustedPayments!.first
          : fallbackPaymentMethod,
      paymentMethods: adjustedPayments,
      receivedAmount: state.receivedAmount,
      change: state.change,
      branchId: state.activeBranchId,
      baseTotal: state.totalAmount,
      adjustedTotal: derived.adjustedTotal,
      paymentAdjustmentNet: derived.netAdjustment,
      paymentAdjustmentDisplayMode:
          PaymentAdjustmentDisplayModeX.resolveFromPayments(
            paymentsWithModes ?? const <PaymentMethod>[],
          ),
    );
    ConfirmSaleFlowLog.step(
      'map_process_sale_event_done',
      detail:
          'items=${items.length} logItems=${logItems.length} '
          'subtotal=$subtotal total=$total totalIva=$totalIva '
          'clientId=${selectedClient?.id} '
          'payments=${event.paymentMethods?.length ?? 0} '
          'received=${state.receivedAmount} change=${state.change} '
          'baseTotal=${event.baseTotal} adjustedTotal=${event.adjustedTotal} '
          'netAdj=${event.paymentAdjustmentNet} '
          'branchId=${event.branchId}',
    );
    return event;
  }

  void selectBranch(int branchId) {
    final branch = _allBranches.firstWhere(
      (b) => b.id == branchId,
      orElse: () => const Branch(
        id: -1,
        name: '',
        afipAvailable: false,
        applyPerIibb: false,
        applyPerVat: false,
      ),
    );
    if (branch.id != -1) {
      emit(
        state.copyWith(activeBranchId: branchId, activeBranchName: branch.name),
      );
    }
  }

  bool get _isNonDefaultClient {
    final clientsState = clientsBloc.state;
    if (clientsState is! ClientsLoaded) return false;
    final selected = clientsState.selectedClient;
    final defaultClient = clientsState.defaultClient;
    if (selected == null || defaultClient == null) return false;
    return selected.id != defaultClient.id;
  }

  void _emitActiveBranch({
    required int? activeBranchId,
    required List<Branch> allowedBranches,
  }) {
    String? activeBranchName;
    if (activeBranchId != null) {
      final activeBranch = _allBranches.firstWhere(
        (b) => b.id == activeBranchId,
        orElse: () => const Branch(
          id: -1,
          name: '',
          afipAvailable: false,
          applyPerIibb: false,
          applyPerVat: false,
        ),
      );
      if (activeBranch.id != -1) {
        activeBranchName = activeBranch.name;
      }
    }

    emit(
      state.copyWith(
        activeBranchId: activeBranchId,
        activeBranchName: activeBranchName,
        allowedBranches: allowedBranches,
      ),
    );
  }

  void _updateActiveBranch() {
    if (_allBranches.isEmpty || _pdvConfig == null) return;

    // Cliente distinto al default: solo la sucursal configurada para otros clientes.
    if (_isNonDefaultClient) {
      final forcedBranchId =
          _pdvConfig?.nonDefaultClientBranchId ?? _pdvConfig?.branchId;
      final forcedBranch = _allBranches.firstWhere(
        (b) => b.id == forcedBranchId,
        orElse: () => const Branch(
          id: -1,
          name: '',
          afipAvailable: false,
          applyPerIibb: false,
          applyPerVat: false,
        ),
      );

      if (forcedBranch.id != -1) {
        _emitActiveBranch(
          activeBranchId: forcedBranch.id,
          allowedBranches: [forcedBranch],
        );
      } else {
        _emitActiveBranch(
          activeBranchId: forcedBranchId,
          allowedBranches: const [],
        );
      }
      return;
    }

    final payments = state.selectedPayments;
    int? activeBranchId;
    List<Branch> allowedBranches = [];

    // Si es devolución o no hay métodos de pago seleccionados, permitimos seleccionar todas las sucursales, seleccionando por defecto la del PDV
    if (_cartMode != CartMode.sale || payments.isEmpty) {
      allowedBranches = List<Branch>.from(_allBranches);
      if (state.activeBranchId != null &&
          allowedBranches.any((b) => b.id == state.activeBranchId)) {
        activeBranchId = state.activeBranchId;
      } else {
        activeBranchId = _pdvConfig?.branchId;
      }
    } else {
      // 1. Obtener la prioridad mínima más alta entre los métodos elegidos
      int maxMinPriority = 0;
      for (final payment in payments) {
        final pmConfig = _paymentMethodsConfig?.paymentMethodsConfig.firstWhere(
          (c) => c.paymentMethodId == payment.id,
          orElse: () => const PaymentMethodConfig(
            paymentMethodId: -1,
            branchesSelected: [],
          ),
        );
        if (pmConfig != null &&
            pmConfig.paymentMethodId != -1 &&
            pmConfig.minBranchPriority != null) {
          if (pmConfig.minBranchPriority! > maxMinPriority) {
            maxMinPriority = pmConfig.minBranchPriority!;
          }
        }
      }

      // 2. Calcular la intersección de sucursales habilitadas que cumplan con la condición de prioridad mínima
      // Los métodos de pago con una prioridad mínima menor que el máximo requerido no restringen la selección.
      Set<int>? commonBranchIds;

      for (final payment in payments) {
        final pmConfig = _paymentMethodsConfig?.paymentMethodsConfig.firstWhere(
          (c) => c.paymentMethodId == payment.id,
          orElse: () => const PaymentMethodConfig(
            paymentMethodId: -1,
            branchesSelected: [],
          ),
        );

        final pmPriority = pmConfig?.minBranchPriority ?? 0;
        if (pmPriority < maxMinPriority) {
          continue;
        }

        final Set<int> allowedForMethod = {};

        if (pmConfig != null && pmConfig.paymentMethodId != -1) {
          // Si tiene sucursales explícitas configuradas
          if (pmConfig.branchesSelected.isNotEmpty) {
            final validBranches = pmConfig.branchesSelected.where((branchId) {
              final branch = _allBranches.firstWhere(
                (b) => b.id == branchId,
                orElse: () => const Branch(
                  id: -1,
                  name: '',
                  afipAvailable: false,
                  applyPerIibb: false,
                  applyPerVat: false,
                ),
              );
              if (branch.id == -1) return false;
              return (branch.priority ?? 0) >= maxMinPriority;
            });
            allowedForMethod.addAll(validBranches);
          } else {
            // Si la lista de sucursales está vacía pero tiene prioridad mínima configurada
            final matchingBranches = _allBranches
                .where((b) => (b.priority ?? 0) >= maxMinPriority)
                .map((b) => b.id);
            allowedForMethod.addAll(matchingBranches);
          }
        } else {
          // Si no hay configuración para este método de pago, permite todas las sucursales que cumplan con la prioridad mínima
          final matchingBranches = _allBranches
              .where((b) => (b.priority ?? 0) >= maxMinPriority)
              .map((b) => b.id);
          allowedForMethod.addAll(matchingBranches);
        }

        // Realizar la intersección de sucursales comunes
        if (commonBranchIds == null) {
          commonBranchIds = allowedForMethod;
        } else {
          commonBranchIds = commonBranchIds.intersection(allowedForMethod);
        }
      }

      // 3. Mapear los IDs comunes a objetos de tipo Branch
      if (commonBranchIds != null && commonBranchIds.isNotEmpty) {
        allowedBranches = _allBranches
            .where((b) => commonBranchIds!.contains(b.id))
            .toList();
      }

      // 4. Determinar la sucursal activa
      if (allowedBranches.isEmpty) {
        // Si no hay intersección o no hay coincidencia, retrocedemos al default del PDV
        final defaultBranch = _allBranches.firstWhere(
          (b) => b.id == _pdvConfig?.branchId,
          orElse: () => const Branch(
            id: -1,
            name: '',
            afipAvailable: false,
            applyPerIibb: false,
            applyPerVat: false,
          ),
        );
        if (defaultBranch.id != -1) {
          allowedBranches = [defaultBranch];
        }
        activeBranchId = _pdvConfig?.branchId;
      } else {
        // Si la sucursal seleccionada anteriormente sigue siendo válida dentro del nuevo conjunto, la conservamos
        final currentActiveInAllowed = allowedBranches.any(
          (b) => b.id == state.activeBranchId,
        );
        if (!currentActiveInAllowed) {
          // De lo contrario, seleccionamos por defecto la de la configuración del PDV si está entre las permitidas
          final hasPdvBranch = allowedBranches.any(
            (b) => b.id == _pdvConfig?.branchId,
          );
          if (hasPdvBranch) {
            activeBranchId = _pdvConfig?.branchId;
          } else {
            // Sino, seleccionamos la que tenga mayor prioridad
            Branch? bestBranch;
            for (final branch in allowedBranches) {
              if (bestBranch == null ||
                  (branch.priority ?? 0) > (bestBranch.priority ?? 0)) {
                bestBranch = branch;
              }
            }
            activeBranchId = bestBranch?.id;
          }
        } else {
          activeBranchId = state.activeBranchId;
        }
      }
    }

    _emitActiveBranch(
      activeBranchId: activeBranchId,
      allowedBranches: allowedBranches,
    );
  }

  ConfirmReturn buildConfirmReturnEvent() {
    final cartState = cartBloc.state;
    final items = cartState is CartLoaded
        ? cartState.items
        : const <CartItem>[];
    final logItems = cartState is CartLoaded
        ? cartState.log
        : const <CartLogEntry>[];

    return ConfirmReturn(
      reasonId: state.selectedReturnReasonId ?? -1,
      items: items,
      logItems: logItems,
      branchId: state.activeBranchId,
    );
  }

  ConfirmStockDispose buildConfirmStockDisposeEvent() {
    final cartState = cartBloc.state;
    final items = cartState is CartLoaded
        ? cartState.items
        : const <CartItem>[];
    final logItems = cartState is CartLoaded
        ? cartState.log
        : const <CartLogEntry>[];
    final reasonId = state.selectedDisposeReasonId ?? -1;
    final matched = state.disposeReasons
        .where((r) => r.id == reasonId)
        .toList();
    final reasonDescription = matched.isEmpty ? '' : matched.first.description;

    return ConfirmStockDispose(
      reasonId: reasonId,
      reasonDescription: reasonDescription,
      items: items,
      logItems: logItems,
    );
  }

  @override
  void emit(CheckoutConfirmationState state) {
    if (isClosed) return;
    super.emit(state);
  }

  @override
  Future<void> close() {
    _cartSubscription.cancel();
    _clientsSubscription.cancel();
    return super.close();
  }
}
