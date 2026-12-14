import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class FetchPaymentMethodCardTypesUsecase {
  final PaymentMethodRepository repository;

  FetchPaymentMethodCardTypesUsecase(this.repository);

  Future<List<PaymentCardTypeAdmin>> call(int paymentMethodId) {
    return repository.fetchPaymentMethodCardTypes(paymentMethodId);
  }
}
