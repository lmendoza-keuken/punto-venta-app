import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class CreatePaymentInstallmentUsecase {
  final PaymentMethodRepository repository;

  CreatePaymentInstallmentUsecase(this.repository);

  Future<PaymentInstallmentAdmin> call({
    required int cardTypeId,
    required CreateInstallmentRequest request,
  }) {
    return repository.createPaymentInstallment(
      cardTypeId: cardTypeId,
      request: request,
    );
  }
}
