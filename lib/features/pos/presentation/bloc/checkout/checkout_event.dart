import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_item.dart';
import 'package:punto_venta_app/features/pos/domain/entities/cart_log_entry.dart';
import 'package:punto_venta_app/features/pos/domain/entities/client.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/presentation/utils/payment_adjustment_display_config.dart';

abstract class CheckoutEvent extends Equatable {
  const CheckoutEvent();

  @override
  List<Object?> get props => [];
}

class ProcessSale extends CheckoutEvent {
  final List<CartItem> items;
  final List<CartLogEntry> logItems;
  final double total;
  final double totalIva;
  final double subtotal;
  final Client? client;
  final PaymentMethod? paymentMethod;
  final List<PaymentMethod>? paymentMethods;
  final double? receivedAmount;
  final double? change;
  final int? branchId;

  /// Sale total before payment-method discount/surcharge.
  final double? baseTotal;

  /// Total the customer pays after payment-method adjustments.
  final double? adjustedTotal;

  /// `adjustedTotal - baseTotal` (positive = net surcharge).
  final double? paymentAdjustmentNet;

  final PaymentAdjustmentDisplayMode paymentAdjustmentDisplayMode;

  const ProcessSale({
    required this.items,
    required this.logItems,
    required this.total,
    required this.totalIva,
    required this.subtotal,
    this.client,
    this.paymentMethod,
    this.paymentMethods,
    this.receivedAmount,
    this.change,
    this.branchId,
    this.baseTotal,
    this.adjustedTotal,
    this.paymentAdjustmentNet,
    this.paymentAdjustmentDisplayMode = PaymentAdjustmentDisplayMode.footer,
  });

  @override
  List<Object?> get props => [
        items,
        logItems,
        total,
        totalIva,
        subtotal,
        client,
        paymentMethod,
        paymentMethods,
        receivedAmount,
        change,
        branchId,
        baseTotal,
        adjustedTotal,
        paymentAdjustmentNet,
        paymentAdjustmentDisplayMode,
      ];
}

class ResetCheckout extends CheckoutEvent {
  const ResetCheckout();
}

class ConfirmReturn extends CheckoutEvent {
  final int reasonId;
  final List<CartItem> items;
  final List<CartLogEntry> logItems;
  final int? branchId;

  const ConfirmReturn({
    required this.reasonId,
    required this.items,
    required this.logItems,
    this.branchId,
  });

  @override
  List<Object?> get props => [reasonId, items, logItems, branchId];
}

class ConfirmStockDispose extends CheckoutEvent {
  final int reasonId;
  final String reasonDescription;
  final List<CartItem> items;
  final List<CartLogEntry> logItems;

  const ConfirmStockDispose({
    required this.reasonId,
    required this.reasonDescription,
    required this.items,
    required this.logItems,
  });

  @override
  List<Object?> get props => [reasonId, reasonDescription, items, logItems];
}
