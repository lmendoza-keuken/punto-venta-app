import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class DeletePaymentCardTypeUsecase {
  final PaymentMethodRepository repository;

  DeletePaymentCardTypeUsecase(this.repository);

  Future<void> call(int cardTypeId) {
    return repository.deletePaymentCardType(cardTypeId);
  }
}
