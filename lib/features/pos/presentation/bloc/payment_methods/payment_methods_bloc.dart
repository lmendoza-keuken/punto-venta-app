import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/features/pos/data/datasources/payment_adjustment_display_local_datasource.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/save_payment_methods_config_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_method_discount_mock.dart';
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

  Future<List<PaymentMethod>> _withDisplayModes(
    List<PaymentMethod> methods,
  ) async {
    final prefs = await adjustmentDisplayLocalDataSource.getPrefs();
    return methods
        .map((pm) {
          final local = prefs[pm.id];
          return pm.copyWith(
            adjustmentDisplayMode: local?.displayMode ??
                pm.adjustmentDisplayMode ??
                kDefaultPaymentAdjustmentDisplayMode,
            discountEnabledWeekdays:
                local?.enabledWeekdays ??
                    pm.discountEnabledWeekdays ??
                    kAllWeekdays,
          );
        })
        .toList(growable: false);
  }

  Future<void> _onLoadPaymentMethods(
      LoadPaymentMethods event, Emitter<PaymentMethodsState> emit) async {
    final currentState = state;
    final currentSelectedPaymentMethod = currentState is PaymentMethodsLoaded
        ? currentState.selectedPaymentMethod
        : null;

    emit(PaymentMethodsLoading());
    try {
      final allPaymentMethods = await fetchPaymentMethods();
      final paymentMethods = await _withDisplayModes(
        applyPaymentMethodDiscountMock(
          allPaymentMethods.where((pm) => pm.deleteAt.isEmpty).toList(),
        ),
      );

      var selectedPaymentMethod = currentSelectedPaymentMethod;
      if ((selectedPaymentMethod == null ||
              !paymentMethods.any((pm) => pm.id == selectedPaymentMethod!.id)) &&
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
                )
              : mocked;
        }
      }

      emit(PaymentMethodsLoaded(
        paymentMethods: paymentMethods,
        selectedPaymentMethod: selectedPaymentMethod,
      ));
    } catch (e) {
      emit(PaymentMethodsError(e.toString()));
    }
  }

  void _onSelectPaymentMethod(
      SelectPaymentMethodEvent event, Emitter<PaymentMethodsState> emit) {
    final incoming = event.paymentMethod;
    final selected =
        incoming == null ? null : applyPaymentMethodDiscountMockOne(incoming);
    final current = state;
    if (current is PaymentMethodsLoaded) {
      emit(PaymentMethodsLoaded(
          paymentMethods: current.paymentMethods,
          selectedPaymentMethod: selected));
    } else {
      emit(PaymentMethodsLoaded(
          paymentMethods: const [], selectedPaymentMethod: selected));
    }
  }

  Future<void> _onSavePaymentMethodsConfig(
      SavePaymentMethodsConfigEvent event,
      Emitter<PaymentMethodsState> emit) async {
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
