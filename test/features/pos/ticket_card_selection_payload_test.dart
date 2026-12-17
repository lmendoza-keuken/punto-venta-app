import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/data/models/completed_order_model.dart';
import 'package:punto_venta_app/features/pos/data/models/invoice_payload_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_item.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_log_entry.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/print_job.dart';
import 'package:punto_venta_app/features/pos/domain/entities/product.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/templates/standard_ticket_template.dart';

void main() {
  const visa = PaymentCardType(
    type: 'visa',
    description: 'Visa',
    installments: [PaymentInstallment(quantity: 6, discount: -15)],
  );
  const credit = PaymentMethod(
    id: 2,
    description: 'Tarjetas de Credito',
    shortDescription: 'TARJETA',
    deleteAt: '',
    amount: 1000,
    discount: -15,
    selectedCardType: visa,
    selectedInstallment: PaymentInstallment(quantity: 6, discount: -15),
  );

  const product = Product(
    id: 1,
    description: 'Producto',
    stock: 1,
    supplierId: 1,
    vat: 21,
    internalTax: 0,
    isWeighted: 'N',
    netWeight: 0,
    categoryId: '1',
    suspendedForSale: 'N',
    suspendedForPurchase: 'N',
    isActive: 'S',
    categoryDescription: 'Cat',
    price: 1000,
    isOnSale: false,
  );
  final logItem = CartLogEntry(
    id: 'log-1',
    type: CartActionType.add,
    item: const CartItem(product: product, quantity: 1, iva: 21),
    timestamp: DateTime(2026, 12, 14),
  );

  test('POST tickets payload includes card_type and installments', () {
    final payload = InvoicePayload.fromPrintJob(
      PrintJob(
        items: const [],
        logItems: const [],
        total: 1150,
        totalTax: 0,
        cashierName: 'Cajero',
        timestamp: DateTime(2026, 12, 14),
        branchNumber: '1',
        paymentMethods: const [credit],
      ),
      const [],
    );

    final json = payload.toJson();
    expect(json.containsKey('discount'), isFalse);
    final methods = json['paymentMethods'] as List;
    final first = methods.first as Map;
    expect(first.containsKey('card_type'), isFalse);
    expect(first.containsKey('installments'), isFalse);
    expect(first.containsKey('discount'), isFalse);
    expect(first.containsKey('discountMode'), isFalse);
    final details = first['details'] as Map;
    expect(details['discount'], -15);
    expect(details['discountMode'], isNotNull);
    expect(details['card_type'], 'visa');
    expect(details['installments'], 6);
  });

  test('items.print_price follows discount display mode', () {
    InvoicePayload payloadFor(PaymentAdjustmentDisplayMode mode) {
      return InvoicePayload.fromPrintJob(
        PrintJob(
          items: const [],
          logItems: [logItem],
          total: 1150,
          totalTax: 0,
          cashierName: 'Cajero',
          timestamp: DateTime(2026, 12, 14),
          branchNumber: '1',
          paymentMethods: const [credit],
          baseTotal: 1000,
          paymentAdjustmentNet: 150,
          paymentAdjustmentDisplayMode: mode,
        ),
        const [],
      );
    }

    final footerItem =
        (payloadFor(PaymentAdjustmentDisplayMode.footer).toJson()['items']
                as List)
            .first as Map;
    expect(footerItem['originalUnitPrice'], 1000);
    expect(footerItem['print_price'], 1000);
    expect(footerItem['unitPrice'], isNot(equals(1000)));

    final inlineItem =
        (payloadFor(PaymentAdjustmentDisplayMode.itemInline).toJson()['items']
                as List)
            .first as Map;
    expect(inlineItem['print_price'], inlineItem['unitPrice']);

    final levelItem =
        (payloadFor(PaymentAdjustmentDisplayMode.itemLevel).toJson()['items']
                as List)
            .first as Map;
    expect(levelItem['print_price'], levelItem['unitPrice']);
  });

  test('GET tickets shape: discount lives in details for report preview', () {
    final parsed = InvoicePayload.fromJson({
      'timestamp': '2026-12-15T12:46:33.147675',
      'cashier': 101,
      'client': {'id': 1, 'name': 'CONSUMIDOR FINAL'},
      'paymentMethods': [
        {
          'id': 2,
          'amount': 1852.65,
          'details': {
            'discount': -15.0,
            'discountMode': 'footer',
            'card_type': 'visa',
            'installments': 6,
          },
        },
      ],
      'total': 1449.9,
      'branch_number': '1',
      'branch_id': 0,
      'totalTax': [
        {'id': 1, 'percentage': 21.0, 'amount': 251.63, 'province_id': null},
      ],
      'items': [
        {
          'id': 'c5f02e02-00e4-463a-831b-7699923ed9b4',
          'type': 'add',
          'productId': 2062,
          'productName': 'HAMBURGUESA',
          'quantity': 1,
          'discount': 10.0,
          'unitPrice': 1198.26,
          'originalUnitPrice': 1331.405,
          'priceListId': 1,
          'taxes': [
            {'id': 1, 'percentage': 21.0, 'amount': 251.63},
          ],
          'is_weighted': 'N',
        },
      ],
    });

    expect(parsed.discount, 0); // root ya no viene
    expect(parsed.paymentMethods.single.discount, -15.0);
    expect(parsed.paymentMethods.single.discountMode, 'footer');
    expect(parsed.paymentMethods.single.cardType, 'visa');
    expect(parsed.paymentMethods.single.installments, 6);
    expect(parsed.logItems.single['discount'], 10.0);
  });

  test('ticket print includes card brand and installment count', () async {
    final commands = await StandardTicketTemplate(
      printJob: PrintJob(
        items: const [],
        logItems: const [],
        total: 1150,
        totalTax: 0,
        cashierName: 'Cajero',
        timestamp: DateTime(2026, 12, 14),
        branchNumber: '1',
        paymentMethods: const [credit],
      ),
    ).build();

    final text = commands
        .where((c) => c.value is String)
        .map((c) => c.value as String)
        .join('\n');
    expect(text, contains('Tarjetas de Credito'));
    expect(text, contains('Visa · 6 cuotas'));
  });

  test('local completed order restores card selection for reprint', () {
    final restored = CompletedOrderModel.fromJson({
      'id': '1',
      'order_number': '1',
      'items': <dynamic>[],
      'logs': <dynamic>[],
      'total': 1150,
      'completed_at': '2026-12-14T12:00:00.000',
      'cashier_name': 'Cajero',
      'total_tax': 0,
      'total_items': 0,
      'show_subtotal_and_tax': true,
      'show_prices_with_tax': false,
      'template_type': 'standard',
      'iibb_tax': 0,
      'vat_perception': 0,
      'internal_tax': 0,
      'payment_methods': [
        {
          'id': 2,
          'description': 'Tarjetas de Credito',
          'short_description': 'TARJETA',
          'delete_at': '',
          'amount': 1150,
          'card_type': 'visa',
          'installments': 6,
        },
      ],
    }).toEntity();

    final pm = restored.paymentMethods!.first;
    expect(pm.selectedCardType?.type, 'visa');
    expect(pm.selectedInstallment?.quantity, 6);
    expect(pm.cardSelectionLabel, 'visa · 6 cuotas');
  });

  test('report preview reads discount/card from paymentMethods.details', () {
    final restored = CompletedOrderModel.fromJson({
      'id': '1',
      'order_number': '1',
      'items': <dynamic>[],
      'logs': <dynamic>[],
      'total': 1852.65,
      'completed_at': '2026-12-15T12:00:00.000',
      'cashier_name': 'Cajero',
      'total_tax': 321.54,
      'total_items': 1,
      'show_subtotal_and_tax': true,
      'show_prices_with_tax': false,
      'template_type': 'standard',
      'iibb_tax': 0,
      'vat_perception': 0,
      'internal_tax': 0,
      'payment_methods': [
        {
          'id': 2,
          'description': 'Tarjetas de Credito',
          'short_description': 'TARJETA',
          'delete_at': '',
          'amount': 1852.65,
          'details': {
            'discount': -15.0,
            'discountMode': 'footer',
            'card_type': 'visa',
            'installments': 6,
          },
        },
      ],
    }).toEntity();

    final pm = restored.paymentMethods!.first;
    expect(pm.discount, -15.0);
    expect(pm.adjustmentDisplayMode, PaymentAdjustmentDisplayMode.footer);
    expect(pm.selectedCardType?.type, 'visa');
    expect(pm.selectedInstallment?.quantity, 6);
  });
}
