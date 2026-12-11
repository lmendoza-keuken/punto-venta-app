import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';

/// Resultado de una corrida del ciclo para un solo método.
class PaymentMethodCycleResult {
  final PaymentMethod payment;
  final double baseAmount;
  final double adjustedAmount;
  final double? receivedAmount;
  final double change;

  const PaymentMethodCycleResult({
    required this.payment,
    required this.baseAmount,
    required this.adjustedAmount,
    required this.receivedAmount,
    required this.change,
  });
}

/// Agregado de N ciclos (1 método = batch de 1).
class PaymentMethodsCycleBatchResult {
  final List<PaymentMethodCycleResult> cycles;
  final List<PaymentMethod> payments;
  final double baseTotal;
  final double adjustedTotal;
  final double netAdjustment;
  final double totalReceived;
  final double change;
  final PaymentAdjustmentResult adjustment;

  const PaymentMethodsCycleBatchResult({
    required this.cycles,
    required this.payments,
    required this.baseTotal,
    required this.adjustedTotal,
    required this.netAdjustment,
    required this.totalReceived,
    required this.change,
    required this.adjustment,
  });
}

/// Ciclo único por método: base → % → ajustado → (efectivo: Paga con / cambio).
///
/// Multi = el mismo ciclo en loop sobre cada método (bases que suman Total venta).
class RunPaymentMethodCycleUseCase {
  const RunPaymentMethodCycleUseCase();

  static bool isCashMethod(PaymentMethod pm) {
    return pm.description.toLowerCase().contains('efectivo') ||
        pm.shortDescription.toLowerCase().contains('efectivo');
  }

  /// Una corrida del ciclo para un método.
  PaymentMethodCycleResult runOne({
    required PaymentMethod payment,
    required double baseAmount,
    required double saleBaseTotal,
    required bool isOnlyMethod,
    bool presetReceived = true,
    String? source,
  }) {
    final isCash = isCashMethod(payment);
    final discount = payment.effectiveDiscount();
    // Un solo medio suele cubrir todo el Total venta. Si el cajero dejó un
    // monto parcial (p.ej. al borrar el 2º medio), respetar esa base.
    final sale = ApplyPaymentMethodDiscountUseCase.round2(saleBaseTotal);
    final stored = ApplyPaymentMethodDiscountUseCase.round2(baseAmount);
    final forceFullSale = isOnlyMethod &&
        (stored <= 0.009 || (stored - sale).abs() < 0.02);
    final base = ApplyPaymentMethodDiscountUseCase.round2(
      forceFullSale ? sale : stored,
    );
    final adjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
      base,
      discount,
    );

    AppLogger.info(
      'PaymentCycle: runOne'
      '${source != null ? ' source=$source' : ''}'
      ' id=${payment.id} name="${payment.description}"'
      ' isCash=$isCash isOnly=$isOnlyMethod'
      ' discount=$discount'
      ' baseIn=$baseAmount saleBase=$saleBaseTotal'
      ' base=$base adjusted=$adjusted'
      ' presetReceived=$presetReceived'
      ' prevReceived=${payment.receivedAmount}',
    );

    if (!isCash) {
      AppLogger.info(
        'PaymentCycle: runOne result id=${payment.id} '
        'branch=nonCash base=$base adjusted=$adjusted received=null change=0',
      );
      return PaymentMethodCycleResult(
        payment: payment.copyWith(
          amount: base,
          clearReceivedAmount: true,
        ),
        baseAmount: base,
        adjustedAmount: adjusted,
        receivedAmount: null,
        change: 0.0,
      );
    }

    final double received;
    final String receivedRule;
    if (presetReceived) {
      // Igual que el resto de medios: precargar Total a cobrar (ajustado),
      // no el Total venta.
      received = adjusted;
      receivedRule = isOnlyMethod
          ? 'singleCash→adjusted'
          : 'multiCash→adjusted';
    } else {
      received = payment.receivedAmount ?? adjusted;
      receivedRule = payment.receivedAmount != null
          ? 'keepEditedReceived'
          : 'fallback→adjusted';
    }

    final rawChange = ApplyPaymentMethodDiscountUseCase.round2(
      received - adjusted,
    );
    final change = rawChange > 0 ? rawChange : 0.0;

    AppLogger.info(
      'PaymentCycle: runOne result id=${payment.id} '
      'branch=cash rule=$receivedRule '
      'base=$base adjusted=$adjusted received=$received change=$change',
    );

    return PaymentMethodCycleResult(
      payment: payment.copyWith(
        amount: base,
        receivedAmount: received,
      ),
      baseAmount: base,
      adjustedAmount: adjusted,
      receivedAmount: received,
      change: change,
    );
  }

  /// Corre el ciclo por cada método y agrega totales.
  ///
  /// [presetCashReceived]: true al inicializar/repartir; false cuando el
  /// cajero ya editó "Paga con" y hay que respetar `receivedAmount`.
  PaymentMethodsCycleBatchResult call({
    required List<PaymentMethod> payments,
    required double saleBaseTotal,
    bool presetCashReceived = true,
    String? source,
  }) {
    final normalizedBase =
        ApplyPaymentMethodDiscountUseCase.round2(saleBaseTotal);
    final isOnly = payments.length == 1;
    final cycles = <PaymentMethodCycleResult>[];

    AppLogger.info(
      'PaymentCycle: BATCH start'
      '${source != null ? ' source=$source' : ''}'
      ' count=${payments.length} isOnly=$isOnly'
      ' saleBase=$normalizedBase presetCash=$presetCashReceived',
    );

    for (var i = 0; i < payments.length; i++) {
      final pm = payments[i];
      final shouldPreset = presetCashReceived && isCashMethod(pm);
      AppLogger.info(
        'PaymentCycle: BATCH loop i=$i/${payments.length} '
        'id=${pm.id} amount=${pm.amount} shouldPreset=$shouldPreset',
      );
      cycles.add(
        runOne(
          payment: pm,
          baseAmount: pm.amount ?? 0.0,
          saleBaseTotal: normalizedBase,
          isOnlyMethod: isOnly,
          presetReceived: shouldPreset,
          source: source,
        ),
      );
    }

    final updatedPayments = cycles.map((c) => c.payment).toList();
    final adjustment = const ApplyPaymentMethodDiscountUseCase()(
      baseTotal: normalizedBase,
      payments: updatedPayments,
    );

    var totalReceived = 0.0;
    for (final cycle in cycles) {
      if (isCashMethod(cycle.payment)) {
        totalReceived += cycle.receivedAmount ?? cycle.adjustedAmount;
      } else {
        totalReceived += cycle.adjustedAmount;
      }
    }
    totalReceived = ApplyPaymentMethodDiscountUseCase.round2(totalReceived);

    final rawChange = ApplyPaymentMethodDiscountUseCase.round2(
      totalReceived - adjustment.adjustedTotal,
    );
    final change = rawChange > 0 ? rawChange : 0.0;

    final perMethodSummary = cycles
        .map(
          (c) =>
              '{id=${c.payment.id} base=${c.baseAmount} adj=${c.adjustedAmount} '
              'recv=${c.receivedAmount} chg=${c.change}}',
        )
        .join(' ');

    AppLogger.info(
      'PaymentCycle: BATCH end'
      '${source != null ? ' source=$source' : ''}'
      ' baseTotal=$normalizedBase adjustedTotal=${adjustment.adjustedTotal}'
      ' netAdj=${adjustment.netAdjustment}'
      ' totalReceived=$totalReceived change=$change'
      ' methods=[$perMethodSummary]',
    );

    return PaymentMethodsCycleBatchResult(
      cycles: cycles,
      payments: updatedPayments,
      baseTotal: normalizedBase,
      adjustedTotal: adjustment.adjustedTotal,
      netAdjustment: adjustment.netAdjustment,
      totalReceived: totalReceived,
      change: change,
      adjustment: adjustment,
    );
  }
}
