import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';

class PatchPaymentMethodLocalConfigUsecase {
  final PaymentMethodRepository repository;

  PatchPaymentMethodLocalConfigUsecase(this.repository);

  Future<PaymentMethod> call({
    required int paymentMethodId,
    required PatchPaymentMethodLocalConfigRequest request,
  }) {
    return repository.patchPaymentMethodLocalConfig(
      paymentMethodId: paymentMethodId,
      request: request,
    );
  }
}
