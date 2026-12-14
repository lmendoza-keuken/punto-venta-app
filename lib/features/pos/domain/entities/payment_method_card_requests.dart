import 'package:punto_venta_app/core/utils/enums.dart';

class CreateInstallmentRequest {
  final int quantity;
  final double discount;

  const CreateInstallmentRequest({required this.quantity, this.discount = 0});
}

class UpdateInstallmentRequest {
  final int? quantity;
  final double? discount;

  const UpdateInstallmentRequest({this.quantity, this.discount});

  bool get isEmpty => quantity == null && discount == null;
}

class CreateCardTypeRequest {
  final String type;
  final String? description;
  final List<CreateInstallmentRequest> installments;

  const CreateCardTypeRequest({
    required this.type,
    this.description,
    this.installments = const [],
  });
}

class UpdateCardTypeRequest {
  final String type;
  final String? description;

  const UpdateCardTypeRequest({required this.type, this.description});
}

/// PATCH local-config. Solo se envían los campos presentes.
/// `includeQrType: true` con `qrType: null` saca el QR.
class PatchPaymentMethodLocalConfigRequest {
  final double? discount;
  final bool includeDiscount;
  final QrType? qrType;
  final bool includeQrType;

  const PatchPaymentMethodLocalConfigRequest({
    this.discount,
    this.includeDiscount = false,
    this.qrType,
    this.includeQrType = false,
  });

  bool get isEmpty => !includeDiscount && !includeQrType;
}
