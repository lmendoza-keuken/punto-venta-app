import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_card_type_admin_model.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_method_card_request_models.dart';
import 'package:punto_venta_app/features/pos/data/models/payment_methods_config_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_card_requests.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/core/utils/enums.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

void main() {
  test('admin card type parses ids for card and installments', () {
    final model = PaymentCardTypeAdminModel.fromJson({
      'id': 7,
      'payment_method_id': 2,
      'type': 'visa',
      'description': 'Visa',
      'installments': [
        {
          'id': 15,
          'quantity': 1,
          'discount': 0.0,
          'discount_enabled_weekdays': [1, 2, 3, 4, 5],
        },
        {
          'id': 16,
          'quantity': 3,
          'discount': -5.0,
          'discount_enabled_weekdays': [1],
        },
      ],
    });

    final entity = model.toEntity();
    expect(entity.id, 7);
    expect(entity.paymentMethodId, 2);
    expect(entity.type, 'visa');
    expect(entity.installments, hasLength(2));
    expect(entity.installments.first.id, 15);
    expect(entity.installments.last.quantity, 3);
    expect(entity.installments.last.discount, -5.0);
    expect(entity.installments.first.discountEnabledWeekdays, [1, 2, 3, 4, 5]);
    expect(entity.installments.last.discountEnabledWeekdays, [1]);
  });

  test('v2 config GET parses card type ids without payment_method_id', () {
    final model = PaymentMethodsConfigModel.fromJson({
      'payment_methods_config': [
        {
          'payment_method_id': 2,
          'min_branch_priority': 0,
          'branches_selected': [1],
          'discount': 10,
          'qr_type': 'MP',
          'discount_mode': 'footer',
          'is_enabled': false,
          'discount_enabled_weekdays': [],
          'card_types': [
            {
              'id': 7,
              'type': 'visa',
              'description': 'Visa',
              'installments': [
                {
                  'id': 15,
                  'quantity': 1,
                  'discount': 0.0,
                  'discount_enabled_weekdays': [1, 2, 3, 4, 5],
                },
                {
                  'id': 16,
                  'quantity': 3,
                  'discount': -10.0,
                  'discount_enabled_weekdays': [1],
                },
              ],
            },
          ],
        },
      ],
    });

    final entity = model.toEntity().paymentMethodsConfig.first;
    expect(entity.discount, 10);
    expect(entity.qrType, QrType.mp);
    expect(entity.discountMode, PaymentAdjustmentDisplayMode.footer);
    expect(entity.isEnabled, isFalse);
    expect(entity.cardTypes, hasLength(1));
    expect(entity.cardTypes.first.id, 7);
    expect(entity.cardTypes.first.paymentMethodId, 2);
    expect(entity.cardTypes.first.installments.last.id, 16);
    expect(entity.cardTypes.first.installments.last.discountEnabledWeekdays, [
      1,
    ]);
  });

  test('v2 config GET accepts camelCase discountMode', () {
    final model = PaymentMethodsConfigModel.fromJson({
      'payment_methods_config': [
        {
          'payment_method_id': 1,
          'branches_selected': [1],
          'discountMode': 'itemInline',
        },
      ],
    });

    expect(
      model.toEntity().paymentMethodsConfig.first.discountMode,
      PaymentAdjustmentDisplayMode.itemInline,
    );
  });

  test('v2 config PUT omits card and installment ids', () {
    final body = PaymentMethodsConfigModel.fromEntity(
      const PaymentMethodsConfig(
        paymentMethodsConfig: [
          PaymentMethodConfig(
            paymentMethodId: 2,
            branchesSelected: [1],
            discount: -5,
            qrType: QrType.pvs,
            discountEnabledWeekdays: [],
            discountMode: PaymentAdjustmentDisplayMode.footer,
            isEnabled: false,
            cardTypes: [
              PaymentCardTypeAdmin(
                id: 7,
                paymentMethodId: 2,
                type: 'visa',
                description: 'Visa',
                installments: [
                  PaymentInstallmentAdmin(
                    id: 15,
                    quantity: 1,
                    discount: 0,
                    discountEnabledWeekdays: [1, 2, 3, 4, 5],
                  ),
                  PaymentInstallmentAdmin(
                    id: 16,
                    quantity: 3,
                    discount: -10,
                    discountEnabledWeekdays: [1],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ).toJson();

    final method = (body['payment_methods_config'] as List).first as Map;
    expect(method['discount'], -5);
    expect(method['qr_type'], 'PVS');
    expect(method['discount_mode'], 'footer');
    expect(method['is_enabled'], isFalse);
    expect(method['discount_enabled_weekdays'], isEmpty);
    final card = method['card_types'] as List;
    final firstCard = card.first as Map;
    expect(firstCard.containsKey('id'), isFalse);
    expect(firstCard.containsKey('payment_method_id'), isFalse);
    expect(firstCard['type'], 'visa');
    expect(firstCard['description'], 'Visa');
    expect(firstCard.containsKey('description'), isTrue);
    final installment = (firstCard['installments'] as List).first as Map;
    expect(installment.containsKey('id'), isFalse);
    expect(installment['quantity'], 1);
    expect(installment['discount'], 0);
    expect(installment['discount_enabled_weekdays'], [1, 2, 3, 4, 5]);
    final second = (firstCard['installments'] as List)[1] as Map;
    expect(second['discount_enabled_weekdays'], [1]);
  });

  test('local-config patch can send qr_type null', () {
    final body = PatchPaymentMethodLocalConfigRequestModel.fromEntity(
      const PatchPaymentMethodLocalConfigRequest(
        discount: -5,
        includeDiscount: true,
        qrType: null,
        includeQrType: true,
      ),
    ).toJson();

    expect(body['discount'], -5);
    expect(body.containsKey('qr_type'), isTrue);
    expect(body['qr_type'], isNull);
  });

  test('create card type omits empty installments', () {
    final body = CreateCardTypeRequestModel.fromEntity(
      const CreateCardTypeRequest(
        type: 'amex',
        description: 'American Express',
      ),
    ).toJson();

    expect(body['type'], 'amex');
    expect(body['description'], 'American Express');
    expect(body.containsKey('installments'), isFalse);
  });

  test('PUT card_types always sends description (fallback to type)', () {
    final body = PaymentCardTypeAdminModel.fromEntity(
      const PaymentCardTypeAdmin(
        paymentMethodId: 2,
        type: 'amex',
        installments: [
          PaymentInstallmentAdmin(quantity: 1, discount: 0),
        ],
      ),
    ).toPutJson();

    expect(body['type'], 'amex');
    expect(body['description'], 'amex');
    expect(body.containsKey('description'), isTrue);
  });

  test('qr helper maps MP', () {
    expect(qrTypeFromJson('MP'), QrType.mp);
  });
}
