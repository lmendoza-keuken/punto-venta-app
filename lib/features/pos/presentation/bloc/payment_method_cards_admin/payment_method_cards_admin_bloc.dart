import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/create_payment_installment_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/delete_payment_installment_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/fetch_payment_method_card_types_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/patch_payment_method_local_config_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/update_payment_card_type_usecase.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/update_payment_installment_usecase.dart';
import 'payment_method_cards_admin_event.dart';
import 'payment_method_cards_admin_state.dart';

class PaymentMethodCardsAdminBloc
    extends Bloc<PaymentMethodCardsAdminEvent, PaymentMethodCardsAdminState> {
  final FetchPaymentMethodCardTypesUsecase fetchCardTypes;
  final CreatePaymentCardTypeUsecase createCardType;
  final UpdatePaymentCardTypeUsecase updateCardType;
  final DeletePaymentCardTypeUsecase deleteCardType;
  final CreatePaymentInstallmentUsecase createInstallment;
  final UpdatePaymentInstallmentUsecase updateInstallment;
  final DeletePaymentInstallmentUsecase deleteInstallment;
  final PatchPaymentMethodLocalConfigUsecase patchLocalConfig;

  PaymentMethodCardsAdminBloc({
    required this.fetchCardTypes,
    required this.createCardType,
    required this.updateCardType,
    required this.deleteCardType,
    required this.createInstallment,
    required this.updateInstallment,
    required this.deleteInstallment,
    required this.patchLocalConfig,
  }) : super(const PaymentMethodCardsAdminState()) {
    on<LoadPaymentMethodCardTypes>(_onLoad);
    on<CreatePaymentCardTypeEvent>(_onCreateCardType);
    on<UpdatePaymentCardTypeEvent>(_onUpdateCardType);
    on<DeletePaymentCardTypeEvent>(_onDeleteCardType);
    on<CreatePaymentInstallmentEvent>(_onCreateInstallment);
    on<UpdatePaymentInstallmentEvent>(_onUpdateInstallment);
    on<DeletePaymentInstallmentEvent>(_onDeleteInstallment);
    on<PatchPaymentMethodLocalConfigEvent>(_onPatchLocalConfig);
    on<ClearPaymentMethodCardsAdminMessage>(_onClearMessage);
  }

  Future<void> _onLoad(
    LoadPaymentMethodCardTypes event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    if (!event.force && state.hasLoaded(event.paymentMethodId)) return;
    if (state.isLoading(event.paymentMethodId)) return;

    emit(
      state.copyWith(
        loadingMethodIds: {...state.loadingMethodIds, event.paymentMethodId},
        clearErrorMessage: true,
      ),
    );

    try {
      final cards = await fetchCardTypes(event.paymentMethodId);
      final next = Map<int, List<PaymentCardTypeAdmin>>.from(
        state.cardTypesByMethod,
      );
      next[event.paymentMethodId] = cards;
      final loading = Set<int>.from(state.loadingMethodIds)
        ..remove(event.paymentMethodId);
      emit(state.copyWith(cardTypesByMethod: next, loadingMethodIds: loading));
    } catch (e) {
      final loading = Set<int>.from(state.loadingMethodIds)
        ..remove(event.paymentMethodId);
      emit(
        state.copyWith(loadingMethodIds: loading, errorMessage: _message(e)),
      );
    }
  }

  Future<void> _onCreateCardType(
    CreatePaymentCardTypeEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    final error = _validateCreateCard(event);
    if (error != null) {
      emit(state.copyWith(errorMessage: error, clearSuccessMessage: true));
      return;
    }
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => createCardType(
        paymentMethodId: event.paymentMethodId,
        request: CreateCardTypeRequest(
          type: event.request.type.trim().toLowerCase(),
          description: event.request.description?.trim(),
          installments: event.request.installments,
        ),
      ),
      successMessage: 'Tipo de tarjeta creado',
    );
  }

  Future<void> _onUpdateCardType(
    UpdatePaymentCardTypeEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    final type = event.request.type.trim().toLowerCase();
    if (type.isEmpty) {
      emit(
        state.copyWith(errorMessage: 'El tipo de tarjeta no puede estar vacío'),
      );
      return;
    }
    if (!RegExp(r'^[a-z]+$').hasMatch(type)) {
      emit(
        state.copyWith(
          errorMessage:
              'Solo letras, sin números, espacios ni caracteres especiales',
        ),
      );
      return;
    }
    final duplicate = state
        .cardTypesFor(event.paymentMethodId)
        .any(
          (card) => card.id != event.cardTypeId && card.type.toLowerCase() == type,
        );
    if (duplicate) {
      emit(
        state.copyWith(
          errorMessage: 'Ya existe ese tipo de tarjeta en este método',
        ),
      );
      return;
    }
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => updateCardType(
        cardTypeId: event.cardTypeId,
        request: UpdateCardTypeRequest(
          type: type,
          description: event.request.description?.trim(),
        ),
      ),
      successMessage: 'Tipo de tarjeta actualizado',
    );
  }

  Future<void> _onDeleteCardType(
    DeletePaymentCardTypeEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => deleteCardType(event.cardTypeId),
      successMessage: 'Tipo de tarjeta eliminado',
    );
  }

  Future<void> _onCreateInstallment(
    CreatePaymentInstallmentEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    if (event.request.quantity <= 0) {
      emit(
        state.copyWith(
          errorMessage: 'La cantidad de cuotas debe ser mayor a 0',
        ),
      );
      return;
    }
    final cards = state.cardTypesFor(event.paymentMethodId);
    PaymentCardTypeAdmin? card;
    for (final item in cards) {
      if (item.id == event.cardTypeId) {
        card = item;
        break;
      }
    }
    final duplicate =
        card?.installments.any(
          (item) => item.quantity == event.request.quantity,
        ) ??
        false;
    if (duplicate) {
      emit(
        state.copyWith(
          errorMessage: 'Esa cantidad de cuotas ya existe en la tarjeta',
        ),
      );
      return;
    }
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => createInstallment(
        cardTypeId: event.cardTypeId,
        request: event.request,
      ),
      successMessage: 'Cuota agregada',
    );
  }

  Future<void> _onUpdateInstallment(
    UpdatePaymentInstallmentEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    if (event.request.isEmpty) {
      emit(state.copyWith(errorMessage: 'No hay cambios para guardar'));
      return;
    }
    if (event.request.quantity != null && event.request.quantity! <= 0) {
      emit(
        state.copyWith(
          errorMessage: 'La cantidad de cuotas debe ser mayor a 0',
        ),
      );
      return;
    }
    if (event.request.quantity != null) {
      final owningCards = state
          .cardTypesFor(event.paymentMethodId)
          .where(
            (card) => card.installments.any((i) => i.id == event.installmentId),
          );
      final duplicate =
          owningCards.isNotEmpty &&
          owningCards.first.installments.any(
            (item) =>
                item.id != event.installmentId &&
                item.quantity == event.request.quantity,
          );
      if (duplicate) {
        emit(
          state.copyWith(
            errorMessage: 'Esa cantidad de cuotas ya existe en la tarjeta',
          ),
        );
        return;
      }
    }
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => updateInstallment(
        installmentId: event.installmentId,
        request: event.request,
      ),
      successMessage: 'Cuota actualizada',
    );
  }

  Future<void> _onDeleteInstallment(
    DeletePaymentInstallmentEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    await _mutate(
      emit,
      paymentMethodId: event.paymentMethodId,
      action: () => deleteInstallment(event.installmentId),
      successMessage: 'Cuota eliminada',
    );
  }

  Future<void> _onPatchLocalConfig(
    PatchPaymentMethodLocalConfigEvent event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) async {
    if (event.request.isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'Indicá un descuento o un tipo de QR para guardar',
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        savingMethodId: event.paymentMethodId,
        clearErrorMessage: true,
        clearSuccessMessage: true,
        clearLastPatchedMethod: true,
      ),
    );
    try {
      final updated = await patchLocalConfig(
        paymentMethodId: event.paymentMethodId,
        request: event.request,
      );
      emit(
        state.copyWith(
          clearSavingMethodId: true,
          successMessage: 'Descuento / QR guardados',
          catalogReloadToken: state.catalogReloadToken + 1,
          lastPatchedMethod: updated,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(clearSavingMethodId: true, errorMessage: _message(e)),
      );
    }
  }

  void _onClearMessage(
    ClearPaymentMethodCardsAdminMessage event,
    Emitter<PaymentMethodCardsAdminState> emit,
  ) {
    emit(state.copyWith(clearErrorMessage: true, clearSuccessMessage: true));
  }

  String? _validateCreateCard(CreatePaymentCardTypeEvent event) {
    final type = event.request.type.trim().toLowerCase();
    if (type.isEmpty) return 'El tipo de tarjeta no puede estar vacío';
    if (!RegExp(r'^[a-z]+$').hasMatch(type)) {
      return 'Solo letras, sin números, espacios ni caracteres especiales';
    }
    final duplicate = state
        .cardTypesFor(event.paymentMethodId)
        .any((card) => card.type.toLowerCase() == type);
    if (duplicate) {
      return 'Ya existe ese tipo de tarjeta en este método';
    }
    final quantities = <int>{};
    for (final installment in event.request.installments) {
      if (installment.quantity <= 0) {
        return 'La cantidad de cuotas debe ser mayor a 0';
      }
      if (!quantities.add(installment.quantity)) {
        return 'Hay cuotas duplicadas en el alta de la tarjeta';
      }
    }
    return null;
  }

  Future<void> _mutate(
    Emitter<PaymentMethodCardsAdminState> emit, {
    required int paymentMethodId,
    required Future<void> Function() action,
    required String successMessage,
  }) async {
    emit(
      state.copyWith(
        savingMethodId: paymentMethodId,
        clearErrorMessage: true,
        clearSuccessMessage: true,
      ),
    );
    try {
      await action();
      final cards = await fetchCardTypes(paymentMethodId);
      final next = Map<int, List<PaymentCardTypeAdmin>>.from(
        state.cardTypesByMethod,
      );
      next[paymentMethodId] = cards;
      emit(
        state.copyWith(
          cardTypesByMethod: next,
          clearSavingMethodId: true,
          successMessage: successMessage,
          catalogReloadToken: state.catalogReloadToken + 1,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(clearSavingMethodId: true, errorMessage: _message(e)),
      );
    }
  }

  String _message(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
