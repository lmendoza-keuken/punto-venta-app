import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pos/domain/entities/dispose_reason.dart';
import 'package:punto_venta_app/features/pos/domain/entities/payment_method.dart';
import 'package:punto_venta_app/features/pos/domain/entities/return_reason.dart';
import 'package:punto_venta_app/features/pos/domain/entities/pdv_config.dart';
import 'package:punto_venta_app/features/pos/domain/usecases/apply_payment_method_discount_usecase.dart';
import 'package:punto_venta_app/features/pos/presentation/bloc/ui/ui_state.dart';

class CheckoutConfirmationState extends Equatable {
  final bool isLoading;
  final double iibbAmount;
  final double vatPerceptionAmount;
  final double internalTaxAmount;
  final double totalAmount;
  final List<ReturnReason> returnReasons;
  final int? selectedReturnReasonId;
  final List<DisposeReason> disposeReasons;
  final int? selectedDisposeReasonId;
  final String? errorMessage;
  final List<PaymentMethod> selectedPayments;
  final double receivedAmount;
  final double change;
  final int? activeBranchId;
  final String? activeBranchName;
  final List<Branch> allowedBranches;

  /// Total after payment-method discount/surcharge.
  final double adjustedTotal;

  /// `adjustedTotal - totalAmount` (positive = net surcharge).
  final double netAdjustment;

  const CheckoutConfirmationState({
    this.isLoading = false,
    this.iibbAmount = 0.0,
    this.vatPerceptionAmount = 0.0,
    this.internalTaxAmount = 0.0,
    this.totalAmount = 0.0,
    this.returnReasons = const [],
    this.selectedReturnReasonId,
    this.disposeReasons = const [],
    this.selectedDisposeReasonId,
    this.errorMessage,
    this.selectedPayments = const [],
    this.receivedAmount = 0.0,
    this.change = 0.0,
    this.activeBranchId,
    this.activeBranchName,
    this.allowedBranches = const [],
    this.adjustedTotal = 0.0,
    this.netAdjustment = 0.0,
  });

  double get totalAllocated =>
      selectedPayments.fold(0.0, (sum, pm) => sum + (pm.amount ?? 0.0));

  static bool _isCash(PaymentMethod pm) =>
      pm.description.toLowerCase().contains('efectivo') ||
      pm.shortDescription.toLowerCase().contains('efectivo');

  /// "Paga con" del primer efectivo, o su ajustado si no hay recibido.
  double? get cashReceivedAmount {
    for (final pm in selectedPayments) {
      if (!_isCash(pm)) continue;
      final adjusted = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        pm.amount ?? 0.0,
        pm.effectiveDiscount(),
      );
      return pm.receivedAmount ?? adjusted;
    }
    return null;
  }

  /// Excedente de bases cubierto por lo puesto en efectivo → se trata como cambio.
  bool get allocationExcessIsCashChange {
    final excess = ApplyPaymentMethodDiscountUseCase.round2(
      totalAllocated - totalAmount,
    );
    if (excess <= 0.009) return false;
    final cashReceived = cashReceivedAmount;
    if (cashReceived == null || cashReceived <= 0.009) return false;
    return excess <= cashReceived + 0.009;
  }

  /// Cuánto falta para poder confirmar (0 si cubre).
  /// Efectivo único: Total a cobrar − Paga con.
  /// Resto: Total venta − Σ bases (o vs cobrado ajustado del medio único).
  double get confirmShortfall {
    if (selectedPayments.isEmpty) return 0.0;
    if (selectedPayments.length == 1) {
      final pm = selectedPayments.first;
      if (_isCash(pm)) {
        final expected = adjustedTotal > 0.009
            ? adjustedTotal
            : ApplyPaymentMethodDiscountUseCase.applyToAmount(
                totalAmount,
                pm.effectiveDiscount(),
              );
        final received = pm.receivedAmount ?? expected;
        final gap = ApplyPaymentMethodDiscountUseCase.round2(
          expected - received,
        );
        return gap > 0.009 ? gap : 0.0;
      }
      final expected = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        totalAmount,
        pm.effectiveDiscount(),
      );
      final current = ApplyPaymentMethodDiscountUseCase.applyToAmount(
        pm.amount ?? 0.0,
        pm.effectiveDiscount(),
      );
      final gap = ApplyPaymentMethodDiscountUseCase.round2(expected - current);
      return gap > 0.009 ? gap : 0.0;
    }
    final gap = ApplyPaymentMethodDiscountUseCase.round2(
      totalAmount - totalAllocated,
    );
    return gap > 0.009 ? gap : 0.0;
  }

  bool isValid(CartMode cartMode) {
    if (cartMode == CartMode.returnMode) {
      return selectedReturnReasonId != null;
    }
    if (cartMode == CartMode.disposeMode) {
      return selectedDisposeReasonId != null;
    }
    if (selectedPayments.isEmpty) {
      return false;
    }
    if (confirmShortfall > 0.009) {
      return false;
    }
    if (selectedPayments.length > 1) {
      final hasEmpty = selectedPayments.any((pm) => (pm.amount ?? 0) <= 0.009);
      if (hasEmpty) return false;
      final allocated =
          double.parse(totalAllocated.toStringAsFixed(2));
      final total = double.parse(totalAmount.toStringAsFixed(2));
      if (allocated == total) return true;
      // Excedente = cambio si no supera lo puesto en efectivo.
      if (allocated > total && allocationExcessIsCashChange) return true;
      return false;
    }
    return true;
  }

  CheckoutConfirmationState copyWith({
    bool? isLoading,
    double? iibbAmount,
    double? vatPerceptionAmount,
    double? internalTaxAmount,
    double? totalAmount,
    List<ReturnReason>? returnReasons,
    int? selectedReturnReasonId,
    List<DisposeReason>? disposeReasons,
    int? selectedDisposeReasonId,
    String? errorMessage,
    List<PaymentMethod>? selectedPayments,
    double? receivedAmount,
    double? change,
    int? activeBranchId,
    String? activeBranchName,
    List<Branch>? allowedBranches,
    bool resetActiveBranch = false,
    double? adjustedTotal,
    double? netAdjustment,
  }) {
    return CheckoutConfirmationState(
      isLoading: isLoading ?? this.isLoading,
      iibbAmount: iibbAmount ?? this.iibbAmount,
      vatPerceptionAmount: vatPerceptionAmount ?? this.vatPerceptionAmount,
      internalTaxAmount: internalTaxAmount ?? this.internalTaxAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      returnReasons: returnReasons ?? this.returnReasons,
      selectedReturnReasonId:
          selectedReturnReasonId ?? this.selectedReturnReasonId,
      disposeReasons: disposeReasons ?? this.disposeReasons,
      selectedDisposeReasonId:
          selectedDisposeReasonId ?? this.selectedDisposeReasonId,
      errorMessage: errorMessage ?? this.errorMessage,
      selectedPayments: selectedPayments ?? this.selectedPayments,
      receivedAmount: receivedAmount ?? this.receivedAmount,
      change: change ?? this.change,
      activeBranchId:
          resetActiveBranch ? null : (activeBranchId ?? this.activeBranchId),
      activeBranchName: resetActiveBranch
          ? null
          : (activeBranchName ?? this.activeBranchName),
      allowedBranches: allowedBranches ?? this.allowedBranches,
      adjustedTotal: adjustedTotal ?? this.adjustedTotal,
      netAdjustment: netAdjustment ?? this.netAdjustment,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        iibbAmount,
        vatPerceptionAmount,
        internalTaxAmount,
        totalAmount,
        returnReasons,
        selectedReturnReasonId,
        disposeReasons,
        selectedDisposeReasonId,
        errorMessage,
        selectedPayments,
        receivedAmount,
        change,
        activeBranchId,
        activeBranchName,
        allowedBranches,
        adjustedTotal,
        netAdjustment,
      ];
}
