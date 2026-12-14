import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';

class PaymentMethodCardsAdminState extends Equatable {
  final Map<int, List<PaymentCardTypeAdmin>> cardTypesByMethod;
  final Set<int> loadingMethodIds;
  final int? savingMethodId;
  final String? errorMessage;
  final String? successMessage;
  final int catalogReloadToken;
  final PaymentMethod? lastPatchedMethod;

  const PaymentMethodCardsAdminState({
    this.cardTypesByMethod = const {},
    this.loadingMethodIds = const {},
    this.savingMethodId,
    this.errorMessage,
    this.successMessage,
    this.catalogReloadToken = 0,
    this.lastPatchedMethod,
  });

  bool isLoading(int paymentMethodId) =>
      loadingMethodIds.contains(paymentMethodId);

  bool isSaving(int paymentMethodId) => savingMethodId == paymentMethodId;

  List<PaymentCardTypeAdmin> cardTypesFor(int paymentMethodId) =>
      cardTypesByMethod[paymentMethodId] ?? const [];

  bool hasLoaded(int paymentMethodId) =>
      cardTypesByMethod.containsKey(paymentMethodId);

  PaymentMethodCardsAdminState copyWith({
    Map<int, List<PaymentCardTypeAdmin>>? cardTypesByMethod,
    Set<int>? loadingMethodIds,
    int? savingMethodId,
    bool clearSavingMethodId = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? successMessage,
    bool clearSuccessMessage = false,
    int? catalogReloadToken,
    PaymentMethod? lastPatchedMethod,
    bool clearLastPatchedMethod = false,
  }) {
    return PaymentMethodCardsAdminState(
      cardTypesByMethod: cardTypesByMethod ?? this.cardTypesByMethod,
      loadingMethodIds: loadingMethodIds ?? this.loadingMethodIds,
      savingMethodId: clearSavingMethodId
          ? null
          : (savingMethodId ?? this.savingMethodId),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccessMessage
          ? null
          : (successMessage ?? this.successMessage),
      catalogReloadToken: catalogReloadToken ?? this.catalogReloadToken,
      lastPatchedMethod: clearLastPatchedMethod
          ? null
          : (lastPatchedMethod ?? this.lastPatchedMethod),
    );
  }

  @override
  List<Object?> get props => [
    cardTypesByMethod,
    loadingMethodIds,
    savingMethodId,
    errorMessage,
    successMessage,
    catalogReloadToken,
    lastPatchedMethod,
  ];
}
