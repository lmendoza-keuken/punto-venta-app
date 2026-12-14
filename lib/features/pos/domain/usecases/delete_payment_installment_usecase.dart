import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class DeletePaymentInstallmentUsecase {
  final PaymentMethodRepository repository;

  DeletePaymentInstallmentUsecase(this.repository);

  Future<void> call(int installmentId) {
    return repository.deletePaymentInstallment(installmentId);
  }
}
