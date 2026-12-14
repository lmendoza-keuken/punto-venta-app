import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class UpdatePaymentCardTypeUsecase {
  final PaymentMethodRepository repository;

  UpdatePaymentCardTypeUsecase(this.repository);

  Future<PaymentCardTypeAdmin> call({
    required int cardTypeId,
    required UpdateCardTypeRequest request,
  }) {
    return repository.updatePaymentCardType(
      cardTypeId: cardTypeId,
      request: request,
    );
  }
}
