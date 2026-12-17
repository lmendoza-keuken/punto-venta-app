import 'package:flutter_test/flutter_test.dart';
import 'package:punto_venta_app/features/pos/presentation/widgets/dialogs/settings/widgets/payment_method_card_types_admin_section.dart';

void main() {
  test('validateCardTypeKey rejects empty, spaces, numbers and special chars', () {
    expect(validateCardTypeKey('', occupiedTypes: {}), isNotNull);
    expect(validateCardTypeKey('visa debit', occupiedTypes: {}), isNotNull);
    expect(validateCardTypeKey('visa!', occupiedTypes: {}), isNotNull);
    expect(validateCardTypeKey('visa_master', occupiedTypes: {}), isNotNull);
    expect(validateCardTypeKey('amex2', occupiedTypes: {}), isNotNull);
  });

  test('validateCardTypeKey rejects duplicates in the same method', () {
    expect(
      validateCardTypeKey('visa', occupiedTypes: {'visa', 'amex'}),
      'Ya existe ese tipo de tarjeta en este método',
    );
  });

  test('validateCardTypeKey accepts lowercase letters only', () {
    expect(validateCardTypeKey('visa', occupiedTypes: {'amex'}), isNull);
    expect(validateCardTypeKey('mastercard', occupiedTypes: {}), isNull);
  });
}
