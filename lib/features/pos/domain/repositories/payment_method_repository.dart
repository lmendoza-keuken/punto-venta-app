import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';

abstract class PaymentMethodRepository {
  Future<List<PaymentMethod>> fetchPaymentMethods();
  Future<PaymentMethodsConfig> fetchPaymentMethodsConfig();

  /// Último GET/PUT exitoso de config v2, si ya se cargó en esta sesión.
  PaymentMethodsConfig? get cachedPaymentMethodsConfig;

  Future<void> savePaymentMethodsConfig(PaymentMethodsConfig config);
  Future<PaymentMethod> patchPaymentMethodLocalConfig({
    required int paymentMethodId,
    required PatchPaymentMethodLocalConfigRequest request,
  });
  Future<List<PaymentCardTypeAdmin>> fetchPaymentMethodCardTypes(
    int paymentMethodId,
  );
  Future<PaymentCardTypeAdmin> createPaymentCardType({
    required int paymentMethodId,
    required CreateCardTypeRequest request,
  });
  Future<PaymentCardTypeAdmin> updatePaymentCardType({
    required int cardTypeId,
    required UpdateCardTypeRequest request,
  });
  Future<void> deletePaymentCardType(int cardTypeId);
  Future<PaymentInstallmentAdmin> createPaymentInstallment({
    required int cardTypeId,
    required CreateInstallmentRequest request,
  });
  Future<PaymentInstallmentAdmin> updatePaymentInstallment({
    required int installmentId,
    required UpdateInstallmentRequest request,
  });
  Future<void> deletePaymentInstallment(int installmentId);
}
