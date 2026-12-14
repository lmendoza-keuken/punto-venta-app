import 'package:punto_venta_app/features/pos/domain/entities/payment_card_type_admin.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method_config.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

/// `true` si alguna marca del admin tiene cuotas.
bool adminCardsHaveInstallments(List<PaymentCardTypeAdmin> cards) {
  return cards.any((card) => card.installments.isNotEmpty);
}

/// Días default de una cuota nueva: los del método si hay alguno; si no, todos.
List<int> defaultInstallmentWeekdays(List<int>? methodDays) {
  if (methodDays == null || methodDays.isEmpty) {
    return List<int>.from(kAllWeekdays);
  }
  return List<int>.from(methodDays);
}

List<int> resolvedInstallmentWeekdays(List<int>? days) {
  return List<int>.from(days ?? kAllWeekdays);
}

List<PaymentCardType> stampCatalogInstallmentWeekdays({
  required List<PaymentCardType> catalogCards,
  required List<PaymentCardTypeAdmin> configCards,
}) {
  return catalogCards
      .map((card) {
        PaymentCardTypeAdmin? match;
        for (final configCard in configCards) {
          if (configCard.type.toLowerCase() == card.type.toLowerCase()) {
            match = configCard;
            break;
          }
        }
        if (match == null) return card;
        return PaymentCardType(
          type: card.type,
          description: card.description,
          installments: card.installments.map((installment) {
            PaymentInstallmentAdmin? admin;
            for (final configInstallment in match!.installments) {
              if (configInstallment.quantity == installment.quantity) {
                admin = configInstallment;
                break;
              }
            }
            return installment.copyWith(
              discountEnabledWeekdays: resolvedInstallmentWeekdays(
                admin?.discountEnabledWeekdays ??
                    installment.discountEnabledWeekdays,
              ),
            );
          }).toList(),
        );
      })
      .toList(growable: false);
}

PaymentInstallment? restampSelectedInstallment(PaymentMethod method) {
  final selected = method.selectedInstallment;
  final cardType = method.selectedCardType;
  final cards = method.cardTypes;
  if (selected == null || cardType == null || cards == null) return selected;
  for (final card in cards) {
    if (card.type != cardType.type) continue;
    for (final installment in card.installments) {
      if (installment.quantity == selected.quantity) return installment;
    }
  }
  return selected;
}

bool catalogInstallmentsMissingWeekdays(PaymentMethod method) {
  final cards = method.cardTypes;
  if (cards == null) return false;
  return cards.any(
    (card) => card.installments.any(
      (installment) => installment.discountEnabledWeekdays == null,
    ),
  );
}

PaymentMethod stampPaymentMethodWeekdaysFromConfig(
  PaymentMethod method,
  PaymentMethodConfig? config,
) {
  if (config == null) return method;
  if (!catalogInstallmentsMissingWeekdays(method)) return method;
  final stampedCards = method.cardTypes == null
      ? null
      : stampCatalogInstallmentWeekdays(
          catalogCards: method.cardTypes!,
          configCards: config.cardTypes,
        );
  final withCards = method.copyWith(cardTypes: stampedCards);
  return withCards.copyWith(
    selectedInstallment: restampSelectedInstallment(withCards),
  );
}
