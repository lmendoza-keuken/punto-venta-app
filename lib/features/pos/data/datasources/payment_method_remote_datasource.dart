import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:punto_venta_app/core/network/error_handler.dart';
import 'package:punto_venta_app/injection_container.dart' as di;

import '../models/payment_card_type_admin_model.dart';
import '../models/payment_method_model.dart';
import '../models/payment_methods_config_model.dart';

part 'payment_method_remote_datasource.g.dart';

@RestApi()
abstract class PaymentMethodService {
  factory PaymentMethodService(Dio dio, {String baseUrl}) =
      _PaymentMethodService;

  @GET('payment_methods/')
  Future<List<PaymentMethodModel>> getPaymentMethods();

  @GET('configuration/payment_methods/v2')
  Future<PaymentMethodsConfigModel> getPaymentMethodsConfig();

  @PUT('configuration/payment_methods/v2')
  Future<PaymentMethodsConfigModel> updatePaymentMethodsConfig(
    @Body() Map<String, dynamic> body,
  );

  @PATCH('payment_methods/{payment_method_id}/local-config')
  Future<PaymentMethodModel> patchPaymentMethodLocalConfig(
    @Path('payment_method_id') int paymentMethodId,
    @Body() Map<String, dynamic> body,
  );

  @GET('payment_methods/{payment_method_id}/card-types')
  Future<List<PaymentCardTypeAdminModel>> getPaymentMethodCardTypes(
    @Path('payment_method_id') int paymentMethodId,
  );

  @POST('payment_methods/{payment_method_id}/card-types')
  Future<PaymentCardTypeAdminModel> createPaymentMethodCardType(
    @Path('payment_method_id') int paymentMethodId,
    @Body() Map<String, dynamic> body,
  );

  @PUT('payment_methods/card-types/{card_type_id}')
  Future<PaymentCardTypeAdminModel> updatePaymentCardType(
    @Path('card_type_id') int cardTypeId,
    @Body() Map<String, dynamic> body,
  );

  @DELETE('payment_methods/card-types/{card_type_id}')
  Future<void> deletePaymentCardType(@Path('card_type_id') int cardTypeId);

  @POST('payment_methods/card-types/{card_type_id}/installments')
  Future<PaymentInstallmentAdminModel> createPaymentInstallment(
    @Path('card_type_id') int cardTypeId,
    @Body() Map<String, dynamic> body,
  );

  @PUT('payment_methods/installments/{installment_id}')
  Future<PaymentInstallmentAdminModel> updatePaymentInstallment(
    @Path('installment_id') int installmentId,
    @Body() Map<String, dynamic> body,
  );

  @DELETE('payment_methods/installments/{installment_id}')
  Future<void> deletePaymentInstallment(
    @Path('installment_id') int installmentId,
  );
}

abstract class PaymentMethodRemoteDatasource {
  Future<List<PaymentMethodModel>> getPaymentMethods();
  Future<PaymentMethodsConfigModel> getPaymentMethodsConfig();
  Future<void> updatePaymentMethodsConfig(PaymentMethodsConfigModel config);
  Future<PaymentMethodModel> patchPaymentMethodLocalConfig(
    int paymentMethodId,
    Map<String, dynamic> body,
  );
  Future<List<PaymentCardTypeAdminModel>> getPaymentMethodCardTypes(
    int paymentMethodId,
  );
  Future<PaymentCardTypeAdminModel> createPaymentMethodCardType(
    int paymentMethodId,
    Map<String, dynamic> body,
  );
  Future<PaymentCardTypeAdminModel> updatePaymentCardType(
    int cardTypeId,
    Map<String, dynamic> body,
  );
  Future<void> deletePaymentCardType(int cardTypeId);
  Future<PaymentInstallmentAdminModel> createPaymentInstallment(
    int cardTypeId,
    Map<String, dynamic> body,
  );
  Future<PaymentInstallmentAdminModel> updatePaymentInstallment(
    int installmentId,
    Map<String, dynamic> body,
  );
  Future<void> deletePaymentInstallment(int installmentId);
}

class PaymentMethodRemoteDatasourceImpl
    implements PaymentMethodRemoteDatasource {
  PaymentMethodService get _apiService => di.sl<PaymentMethodService>();

  PaymentMethodRemoteDatasourceImpl();

  @override
  Future<List<PaymentMethodModel>> getPaymentMethods() async {
    try {
      return await _apiService.getPaymentMethods();
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al obtener métodos de pago',
        ),
      );
    }
  }

  @override
  Future<PaymentMethodsConfigModel> getPaymentMethodsConfig() async {
    try {
      return await _apiService.getPaymentMethodsConfig();
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage:
              'Error al obtener la configuración de métodos de pago',
        ),
      );
    }
  }

  @override
  Future<void> updatePaymentMethodsConfig(
    PaymentMethodsConfigModel config,
  ) async {
    try {
      await _apiService.updatePaymentMethodsConfig(config.toJson());
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage:
              'Error al guardar la configuración de métodos de pago',
        ),
      );
    }
  }

  @override
  Future<PaymentMethodModel> patchPaymentMethodLocalConfig(
    int paymentMethodId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.patchPaymentMethodLocalConfig(
        paymentMethodId,
        body,
      );
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage:
              'Error al guardar el descuento o QR del método de pago',
        ),
      );
    }
  }

  @override
  Future<List<PaymentCardTypeAdminModel>> getPaymentMethodCardTypes(
    int paymentMethodId,
  ) async {
    try {
      return await _apiService.getPaymentMethodCardTypes(paymentMethodId);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al obtener tipos de tarjeta',
        ),
      );
    }
  }

  @override
  Future<PaymentCardTypeAdminModel> createPaymentMethodCardType(
    int paymentMethodId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.createPaymentMethodCardType(
        paymentMethodId,
        body,
      );
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al crear el tipo de tarjeta',
        ),
      );
    }
  }

  @override
  Future<PaymentCardTypeAdminModel> updatePaymentCardType(
    int cardTypeId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.updatePaymentCardType(cardTypeId, body);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al actualizar el tipo de tarjeta',
        ),
      );
    }
  }

  @override
  Future<void> deletePaymentCardType(int cardTypeId) async {
    try {
      await _apiService.deletePaymentCardType(cardTypeId);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al eliminar el tipo de tarjeta',
        ),
      );
    }
  }

  @override
  Future<PaymentInstallmentAdminModel> createPaymentInstallment(
    int cardTypeId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.createPaymentInstallment(cardTypeId, body);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(e, defaultMessage: 'Error al crear la cuota'),
      );
    }
  }

  @override
  Future<PaymentInstallmentAdminModel> updatePaymentInstallment(
    int installmentId,
    Map<String, dynamic> body,
  ) async {
    try {
      return await _apiService.updatePaymentInstallment(installmentId, body);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al actualizar la cuota',
        ),
      );
    }
  }

  @override
  Future<void> deletePaymentInstallment(int installmentId) async {
    try {
      await _apiService.deletePaymentInstallment(installmentId);
    } catch (e) {
      throw Exception(
        ErrorHandler.handleError(
          e,
          defaultMessage: 'Error al eliminar la cuota',
        ),
      );
    }
  }
}
