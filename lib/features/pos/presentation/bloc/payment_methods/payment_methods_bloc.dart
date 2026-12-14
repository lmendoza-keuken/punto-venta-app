import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/save_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_discount_mock.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_weekday_rules.dart';

import 'payment_methods_event.dart';
import 'payment_methods_state.dart';

class PaymentMethodsBloc
    extends Bloc<PaymentMethodsEvent, PaymentMethodsState> {
  final FetchPaymentMethodsUsecase fetchPaymentMethods;
  final FetchPaymentMethodsConfigUsecase fetchPaymentMethodsConfig;
  final SavePaymentMethodsConfigUsecase savePaymentMethodsConfig;
  final PaymentAdjustmentDisplayLocalDataSource
  adjustmentDisplayLocalDataSource;

  PaymentMethodsBloc({
    required this.fetchPaymentMethods,
    required this.fetchPaymentMethodsConfig,
    required this.savePaymentMethodsConfig,
    required this.adjustmentDisplayLocalDataSource,
  }) : super(PaymentMethodsInitial()) {
    on<LoadPaymentMethods>(_onLoadPaymentMethods);
    on<SelectPaymentMethodEvent>(_onSelectPaymentMethod);
    on<SavePaymentMethodsConfigEvent>(_onSavePaymentMethodsConfig);
  }

  /// Une catálogo (`GET payment_methods/`: `%`, días y `discount_mode`)
  /// + config v2. Si una cuota llega sin días, los completa desde GET v2.
  Future<List<PaymentMethod>> _withDisplayModes(
    List<PaymentMethod> methods,
  ) async {
    final localPrefs = await adjustmentDisplayLocalDataSource.getPrefs();
    Map<int, List<int>?> weekdaysByMethod = {};
    Map<int, double?> discountByMethod = {};
    Map<int, PaymentMethodConfig> configByMethod = {};
    try {
      final config = await fetchPaymentMethodsConfig();
      weekdaysByMethod = {
        for (final c in config.paymentMethodsConfig)
          c.paymentMethodId: c.discountEnabledWeekdays,
      };
      discountByMethod = {
        for (final c in config.paymentMethodsConfig)
          c.paymentMethodId: c.discount,
      };
      configByMethod = {
        for (final c in config.paymentMethodsConfig) c.paymentMethodId: c,
      };
    } catch (_) {
      // Sin config: se usan prefs / default.
    }

    final mergedLocal = Map<int, PaymentMethodAdjustmentLocalPrefs>.from(
      localPrefs,
    );
    final result = <PaymentMethod>[];

    for (final pm in methods) {
      final local = localPrefs[pm.id];
      final fromConfig = weekdaysByMethod[pm.id];
      final days =
          pm.discountEnabledWeekdays ??
          fromConfig ??
          local?.enabledWeekdays ??
          kAllWeekdays;
      final mode =
          pm.adjustmentDisplayMode ??
          configByMethod[pm.id]?.discountMode ??
          local?.displayMode ??
          kDefaultPaymentAdjustmentDisplayMode;

      mergedLocal[pm.id] = PaymentMethodAdjustmentLocalPrefs(
        displayMode: mode,
        enabledWeekdays: List<int>.from(days),
      );

      final configDiscount = discountByMethod[pm.id];
      final stamped = stampPaymentMethodWeekdaysFromConfig(
        pm,
        configByMethod[pm.id],
      );
      result.add(
        stamped.copyWith(
          adjustmentDisplayMode: mode,
          discountEnabledWeekdays: List<int>.from(days),
          discount: pm.discount ?? configDiscount,
          isEnabled: configByMethod[pm.id]?.isEnabled ?? pm.isEnabled,
        ),
      );
    }

    try {
      await adjustmentDisplayLocalDataSource.savePrefs(mergedLocal);
    } catch (_) {
      // Cache best-effort; el cobro igual usa los PM ya stampados.
    }

    return result;
  }

  PaymentMethod _hydrateSelected(PaymentMethod method) {
    return applyPaymentMethodDiscountMockOne(
      adjustmentDisplayLocalDataSource.hydrate(method),
    );
  }

  Future<void> _onLoadPaymentMethods(
    LoadPaymentMethods event,
    Emitter<PaymentMethodsState> emit,
  ) async {
    final currentState = state;
    final currentSelectedPaymentMethod = currentState is PaymentMethodsLoaded
        ? currentState.selectedPaymentMethod
        : null;

    emit(PaymentMethodsLoading());
    try {
      final allPaymentMethods = await fetchPaymentMethods();
      final stampedMethods = await _withDisplayModes(
        applyPaymentMethodDiscountMock(
          allPaymentMethods.where((pm) => !pm.isDeleted).toList(),
        ),
      );
      final paymentMethods = stampedMethods
          .where((pm) => pm.isAvailableForCheckout)
          .toList();

      var selectedPaymentMethod = currentSelectedPaymentMethod;
      if ((selectedPaymentMethod == null ||
              !paymentMethods.any(
                (pm) => pm.id == selectedPaymentMethod!.id,
              )) &&
          paymentMethods.isNotEmpty) {
        selectedPaymentMethod = paymentMethods.first;
      } else if (paymentMethods.isEmpty) {
        selectedPaymentMethod = null;
      } else {
        final kept = selectedPaymentMethod;
        if (kept != null) {
          final mocked = applyPaymentMethodDiscountMockOne(kept);
          final match = paymentMethods.where((pm) => pm.id == mocked.id);
          selectedPaymentMethod = match.isNotEmpty
              ? match.first.copyWith(
                  amount: mocked.amount,
                  receivedAmount: mocked.receivedAmount,
                  details: mocked.details,
                  discount: mocked.discount,
                  selectedCardType: mocked.selectedCardType,
                  selectedInstallment: restampSelectedInstallment(
                    match.first.copyWith(
                      selectedCardType: mocked.selectedCardType,
                      selectedInstallment: mocked.selectedInstallment,
                    ),
                  ),
                )
              : mocked;
        }
      }

      emit(
        PaymentMethodsLoaded(
          paymentMethods: paymentMethods,
          selectedPaymentMethod: selectedPaymentMethod,
        ),
      );
    } catch (e) {
      emit(PaymentMethodsError(e.toString()));
    }
  }

  void _onSelectPaymentMethod(
    SelectPaymentMethodEvent event,
    Emitter<PaymentMethodsState> emit,
  ) {
    final incoming = event.paymentMethod;
    PaymentMethod? selected;
    if (incoming != null) {
      final current = state;
      // Preferir el del catálogo (ya con prefs) y conservar datos de cobro.
      if (current is PaymentMethodsLoaded) {
        final match = current.paymentMethods.where(
          (pm) => pm.id == incoming.id,
        );
        if (match.isNotEmpty) {
          selected = match.first.copyWith(
            amount: incoming.amount,
            receivedAmount: incoming.receivedAmount,
            details: incoming.details,
            discount: incoming.discount,
            qrType: incoming.qrType,
            cardTypes: incoming.cardTypes,
            selectedCardType: incoming.selectedCardType,
            selectedInstallment: incoming.selectedInstallment,
            clearCardSelection:
                incoming.selectedCardType == null &&
                incoming.selectedInstallment == null,
          );
        }
      }
      selected = _hydrateSelected(selected ?? incoming);
    }
    final current = state;
    if (current is PaymentMethodsLoaded) {
      emit(
        PaymentMethodsLoaded(
          paymentMethods: current.paymentMethods,
          selectedPaymentMethod: selected,
        ),
      );
    } else {
      emit(
        PaymentMethodsLoaded(
          paymentMethods: const [],
          selectedPaymentMethod: selected,
        ),
      );
    }
  }

  Future<void> _onSavePaymentMethodsConfig(
    SavePaymentMethodsConfigEvent event,
    Emitter<PaymentMethodsState> emit,
  ) async {
    emit(PaymentMethodsSaving());
    try {
      await savePaymentMethodsConfig(event.config);
      emit(PaymentMethodsConfigSaved());
      add(LoadPaymentMethods());
    } catch (e) {
      emit(PaymentMethodsError(e.toString()));
    }
  }
}
