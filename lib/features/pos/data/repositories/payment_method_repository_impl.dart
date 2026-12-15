import 'package:punto_venta_app/features/pos/data/datasources/payment_method_remote_datasource.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_method_card_request_models.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_methods_config_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/domain/repositories/payment_method_repository.dart';
import 'package:punto_venta_app/features/pos/data/mocks/payment_method_deleted_at_mock.dart';

class PaymentMethodRepositoryImpl implements PaymentMethodRepository {
  final PaymentMethodRemoteDatasource remoteDataSource;
  PaymentMethodsConfig? _cachedConfig;

  PaymentMethodRepositoryImpl({required this.remoteDataSource});

  @override
  PaymentMethodsConfig? get cachedPaymentMethodsConfig => _cachedConfig;

  @override
  Future<List<PaymentMethod>> fetchPaymentMethods() async {
    try {
      final models = await remoteDataSource.getPaymentMethods();
      return applyPaymentMethodDeletedAtMock(
        models.map((m) => m.toEntity()).toList(),
      );
    } catch (e) {
      throw Exception('Error al cargar métodos de pago: $e');
    }
  }

  @override
  Future<PaymentMethodsConfig> fetchPaymentMethodsConfig() async {
    try {
      final model = await remoteDataSource.getPaymentMethodsConfig();
      final entity = model.toEntity();
      _cachedConfig = entity;
      return entity;
    } catch (e) {
      // Si ya hubo un GET/PUT en esta sesión, reutilizarlo.
      return _cachedConfig ??
          const PaymentMethodsConfig(paymentMethodsConfig: []);
    }
  }

  @override
  Future<void> savePaymentMethodsConfig(PaymentMethodsConfig config) async {
    try {
      final model = PaymentMethodsConfigModel.fromEntity(config);
      await remoteDataSource.updatePaymentMethodsConfig(model);
      _cachedConfig = config;
    } catch (e) {
      throw Exception(
        'Error al guardar la configuración de métodos de pago: $e',
      );
    }
  }

  @override
  Future<PaymentMethod> patchPaymentMethodLocalConfig({
    required int paymentMethodId,
    required PatchPaymentMethodLocalConfigRequest request,
  }) async {
    try {
      final body = PatchPaymentMethodLocalConfigRequestModel.fromEntity(
        request,
      ).toJson();
      final model = await remoteDataSource.patchPaymentMethodLocalConfig(
        paymentMethodId,
        body,
      );
      return model.toEntity(inferQrTypeIfMissing: false);
    } catch (e) {
      throw Exception(
        'Error al guardar el descuento o QR del método de pago: $e',
      );
    }
  }

  @override
  Future<List<PaymentCardTypeAdmin>> fetchPaymentMethodCardTypes(
    int paymentMethodId,
  ) async {
    try {
      final models = await remoteDataSource.getPaymentMethodCardTypes(
        paymentMethodId,
      );
      return models.map((m) => m.toEntity()).toList();
    } catch (e) {
      throw Exception('Error al cargar tipos de tarjeta: $e');
    }
  }

  @override
  Future<PaymentCardTypeAdmin> createPaymentCardType({
    required int paymentMethodId,
    required CreateCardTypeRequest request,
  }) async {
    try {
      final body = CreateCardTypeRequestModel.fromEntity(request).toJson();
      final model = await remoteDataSource.createPaymentMethodCardType(
        paymentMethodId,
        body,
      );
      return model.toEntity();
    } catch (e) {
      throw Exception('Error al crear el tipo de tarjeta: $e');
    }
  }

  @override
  Future<PaymentCardTypeAdmin> updatePaymentCardType({
    required int cardTypeId,
    required UpdateCardTypeRequest request,
  }) async {
    try {
      final body = UpdateCardTypeRequestModel.fromEntity(request).toJson();
      final model = await remoteDataSource.updatePaymentCardType(
        cardTypeId,
        body,
      );
      return model.toEntity();
    } catch (e) {
      throw Exception('Error al actualizar el tipo de tarjeta: $e');
    }
  }

  @override
  Future<void> deletePaymentCardType(int cardTypeId) async {
    try {
      await remoteDataSource.deletePaymentCardType(cardTypeId);
    } catch (e) {
      throw Exception('Error al eliminar el tipo de tarjeta: $e');
    }
  }

  @override
  Future<PaymentInstallmentAdmin> createPaymentInstallment({
    required int cardTypeId,
    required CreateInstallmentRequest request,
  }) async {
    try {
      final body = CreateInstallmentRequestModel.fromEntity(request).toJson();
      final model = await remoteDataSource.createPaymentInstallment(
        cardTypeId,
        body,
      );
      return model.toEntity();
    } catch (e) {
      throw Exception('Error al crear la cuota: $e');
    }
  }

  @override
  Future<PaymentInstallmentAdmin> updatePaymentInstallment({
    required int installmentId,
    required UpdateInstallmentRequest request,
  }) async {
    try {
      final body = UpdateInstallmentRequestModel.fromEntity(request).toJson();
      final model = await remoteDataSource.updatePaymentInstallment(
        installmentId,
        body,
      );
      return model.toEntity();
    } catch (e) {
      throw Exception('Error al actualizar la cuota: $e');
    }
  }

  @override
  Future<void> deletePaymentInstallment(int installmentId) async {
    try {
      await remoteDataSource.deletePaymentInstallment(installmentId);
    } catch (e) {
      throw Exception('Error al eliminar la cuota: $e');
    }
  }
}
