import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/data/models/completed_order_model.dart';
import 'package:punto_venta_app/features/pos/data/models/invoice_payload_model.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/print_job.dart';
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
    final methods = json['paymentMethods'] as List;
    final first = methods.first as Map;
    expect(first['card_type'], 'visa');
    expect(first['installments'], 6);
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
}
