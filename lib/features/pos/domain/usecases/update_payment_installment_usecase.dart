import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class UpdatePaymentInstallmentUsecase {
  final PaymentMethodRepository repository;

  UpdatePaymentInstallmentUsecase(this.repository);

  Future<PaymentInstallmentAdmin> call({
    required int installmentId,
    required UpdateInstallmentRequest request,
  }) {
    return repository.updatePaymentInstallment(
      installmentId: installmentId,
      request: request,
    );
  }
}
