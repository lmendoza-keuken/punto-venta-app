import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';

class CreateInstallmentRequestModel {
  final int quantity;
  final double discount;

  const CreateInstallmentRequestModel({
    required this.quantity,
    required this.discount,
  });

  factory CreateInstallmentRequestModel.fromEntity(
    CreateInstallmentRequest entity,
  ) {
    return CreateInstallmentRequestModel(
      quantity: entity.quantity,
      discount: entity.discount,
    );
  }

  Map<String, dynamic> toJson() => {'quantity': quantity, 'discount': discount};
}

class UpdateInstallmentRequestModel {
  final int? quantity;
  final double? discount;

  const UpdateInstallmentRequestModel({this.quantity, this.discount});

  factory UpdateInstallmentRequestModel.fromEntity(
    UpdateInstallmentRequest entity,
  ) {
    return UpdateInstallmentRequestModel(
      quantity: entity.quantity,
      discount: entity.discount,
    );
  }

  Map<String, dynamic> toJson() => {
    if (quantity != null) 'quantity': quantity,
    if (discount != null) 'discount': discount,
  };
}

class CreateCardTypeRequestModel {
  final String type;
  final String? description;
  final List<CreateInstallmentRequestModel> installments;

  const CreateCardTypeRequestModel({
    required this.type,
    this.description,
    this.installments = const [],
  });

  factory CreateCardTypeRequestModel.fromEntity(CreateCardTypeRequest entity) {
    return CreateCardTypeRequestModel(
      type: entity.type,
      description: entity.description,
      installments: entity.installments
          .map(CreateInstallmentRequestModel.fromEntity)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    final trimmed = description?.trim() ?? '';
    return {
      'type': type,
      'description': trimmed.isEmpty ? type : trimmed,
      if (installments.isNotEmpty)
        'installments': installments.map((e) => e.toJson()).toList(),
    };
  }
}

class UpdateCardTypeRequestModel {
  final String type;
  final String? description;

  const UpdateCardTypeRequestModel({required this.type, this.description});

  factory UpdateCardTypeRequestModel.fromEntity(UpdateCardTypeRequest entity) {
    return UpdateCardTypeRequestModel(
      type: entity.type,
      description: entity.description,
    );
  }

  Map<String, dynamic> toJson() {
    final trimmed = description?.trim() ?? '';
    return {
      'type': type,
      'description': trimmed.isEmpty ? type : trimmed,
    };
  }
}

class PatchPaymentMethodLocalConfigRequestModel {
  final double? discount;
  final bool includeDiscount;
  final QrType? qrType;
  final bool includeQrType;

  const PatchPaymentMethodLocalConfigRequestModel({
    this.discount,
    this.includeDiscount = false,
    this.qrType,
    this.includeQrType = false,
  });

  factory PatchPaymentMethodLocalConfigRequestModel.fromEntity(
    PatchPaymentMethodLocalConfigRequest entity,
  ) {
    return PatchPaymentMethodLocalConfigRequestModel(
      discount: entity.discount,
      includeDiscount: entity.includeDiscount,
      qrType: entity.qrType,
      includeQrType: entity.includeQrType,
    );
  }

  Map<String, dynamic> toJson() => {
    if (includeDiscount) 'discount': discount,
    if (includeQrType) 'qr_type': qrTypeToJson(qrType),
  };
}
