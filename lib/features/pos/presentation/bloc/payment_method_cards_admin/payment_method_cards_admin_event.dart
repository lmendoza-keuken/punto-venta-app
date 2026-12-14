import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';

abstract class PaymentMethodCardsAdminEvent extends Equatable {
  const PaymentMethodCardsAdminEvent();

  @override
  List<Object?> get props => [];
}

class LoadPaymentMethodCardTypes extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final bool force;

  const LoadPaymentMethodCardTypes(this.paymentMethodId, {this.force = false});

  @override
  List<Object?> get props => [paymentMethodId, force];
}

class CreatePaymentCardTypeEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final CreateCardTypeRequest request;

  const CreatePaymentCardTypeEvent({
    required this.paymentMethodId,
    required this.request,
  });

  @override
  List<Object?> get props => [
    paymentMethodId,
    request.type,
    request.description,
  ];
}

class UpdatePaymentCardTypeEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final int cardTypeId;
  final UpdateCardTypeRequest request;

  const UpdatePaymentCardTypeEvent({
    required this.paymentMethodId,
    required this.cardTypeId,
    required this.request,
  });

  @override
  List<Object?> get props => [paymentMethodId, cardTypeId, request.type];
}

class DeletePaymentCardTypeEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final int cardTypeId;

  const DeletePaymentCardTypeEvent({
    required this.paymentMethodId,
    required this.cardTypeId,
  });

  @override
  List<Object?> get props => [paymentMethodId, cardTypeId];
}

class CreatePaymentInstallmentEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final int cardTypeId;
  final CreateInstallmentRequest request;

  const CreatePaymentInstallmentEvent({
    required this.paymentMethodId,
    required this.cardTypeId,
    required this.request,
  });

  @override
  List<Object?> get props => [paymentMethodId, cardTypeId, request.quantity];
}

class UpdatePaymentInstallmentEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final int installmentId;
  final UpdateInstallmentRequest request;

  const UpdatePaymentInstallmentEvent({
    required this.paymentMethodId,
    required this.installmentId,
    required this.request,
  });

  @override
  List<Object?> get props => [
    paymentMethodId,
    installmentId,
    request.quantity,
    request.discount,
  ];
}

class DeletePaymentInstallmentEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final int installmentId;

  const DeletePaymentInstallmentEvent({
    required this.paymentMethodId,
    required this.installmentId,
  });

  @override
  List<Object?> get props => [paymentMethodId, installmentId];
}

class PatchPaymentMethodLocalConfigEvent extends PaymentMethodCardsAdminEvent {
  final int paymentMethodId;
  final PatchPaymentMethodLocalConfigRequest request;

  const PatchPaymentMethodLocalConfigEvent({
    required this.paymentMethodId,
    required this.request,
  });

  @override
  List<Object?> get props => [
    paymentMethodId,
    request.discount,
    request.includeDiscount,
    request.qrType,
    request.includeQrType,
  ];
}

class ClearPaymentMethodCardsAdminMessage
    extends PaymentMethodCardsAdminEvent {}
