import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class CreatePaymentCardTypeUsecase {
  final PaymentMethodRepository repository;

  CreatePaymentCardTypeUsecase(this.repository);

  Future<PaymentCardTypeAdmin> call({
    required int paymentMethodId,
    required CreateCardTypeRequest request,
  }) {
    return repository.createPaymentCardType(
      paymentMethodId: paymentMethodId,
      request: request,
    );
  }
}
