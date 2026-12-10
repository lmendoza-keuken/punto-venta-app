class PdvConfig {
  final int? pdvId;
  final int? branchId;
  final int? nonDefaultClientBranchId;
  final String? branchNumber;
  final bool? offlineMode;
  final int? creditNoteDaysLimit;
  final int? checkUpdatePeriod;
  final bool? showTotalSaleToCashier;
  /// Escaneo continuo con cámara en el buscador POS (modo barcode), sin fullscreen.
  final bool? autoCameraBarcodeScan;

  /// Cómo imprimir desc./recargo de medios: `itemLevel` | `footer`.
  /// Preferencia local del PDV (no se envía al back todavía).
  final String? paymentAdjustmentDisplayMode;

  const PdvConfig({
    this.pdvId,
    this.branchId,
    this.nonDefaultClientBranchId,
    this.branchNumber,
    this.offlineMode,
    this.creditNoteDaysLimit,
    this.checkUpdatePeriod,
    this.showTotalSaleToCashier,
    this.autoCameraBarcodeScan,
    this.paymentAdjustmentDisplayMode,
  });

  PdvConfig copyWith({
    int? pdvId,
    int? branchId,
    int? nonDefaultClientBranchId,
    String? branchNumber,
    bool? offlineMode,
    int? creditNoteDaysLimit,
    int? checkUpdatePeriod,
    bool? showTotalSaleToCashier,
    bool? autoCameraBarcodeScan,
    String? paymentAdjustmentDisplayMode,
  }) {
    return PdvConfig(
      pdvId: pdvId ?? this.pdvId,
      branchId: branchId ?? this.branchId,
      nonDefaultClientBranchId:
          nonDefaultClientBranchId ?? this.nonDefaultClientBranchId,
      branchNumber: branchNumber ?? this.branchNumber,
      offlineMode: offlineMode ?? this.offlineMode,
      creditNoteDaysLimit: creditNoteDaysLimit ?? this.creditNoteDaysLimit,
      checkUpdatePeriod: checkUpdatePeriod ?? this.checkUpdatePeriod,
      showTotalSaleToCashier:
          showTotalSaleToCashier ?? this.showTotalSaleToCashier,
      autoCameraBarcodeScan:
          autoCameraBarcodeScan ?? this.autoCameraBarcodeScan,
      paymentAdjustmentDisplayMode: paymentAdjustmentDisplayMode ??
          this.paymentAdjustmentDisplayMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'delivery_location_id': pdvId,
        'branch_id': branchId,
        'non_default_client_branch_id': nonDefaultClientBranchId,
        'branch_number': branchNumber,
        'offline_mode': offlineMode,
        'credit_note_days_limit': creditNoteDaysLimit,
        'check_update_period': checkUpdatePeriod,
        'show_total_sale_to_cashier': showTotalSaleToCashier,
        'auto_camera_barcode_scan': autoCameraBarcodeScan,
        'payment_adjustment_display_mode': paymentAdjustmentDisplayMode,
      };

  Map<String, dynamic> toUpdateJson() {
    final Map<String, dynamic> data = {};
    if (pdvId != null) data['delivery_location_id'] = pdvId;
    if (branchId != null) data['branch_id'] = branchId;
    if (nonDefaultClientBranchId != null) {
      data['non_default_client_branch_id'] = nonDefaultClientBranchId;
    }
    if (creditNoteDaysLimit != null) {
      data['credit_note_days_limit'] = creditNoteDaysLimit;
    }
    if (checkUpdatePeriod != null) {
      data['check_update_period'] = checkUpdatePeriod;
    }
    if (showTotalSaleToCashier != null) {
      data['show_total_sale_to_cashier'] = showTotalSaleToCashier;
    }
    if (autoCameraBarcodeScan != null) {
      data['auto_camera_barcode_scan'] = autoCameraBarcodeScan;
    }
    return data;
  }

  Map<String, dynamic> toUpdateOfflineModeJson() {
    final Map<String, dynamic> data = {};
    if (offlineMode != null) data['offline_mode'] = offlineMode;
    return data;
  }

  factory PdvConfig.fromJson(Map<String, dynamic> json) => PdvConfig(
        pdvId: json['delivery_location_id'] as int?,
        branchId: json['branch_id'] as int?,
        nonDefaultClientBranchId:
            json['non_default_client_branch_id'] as int?,
        branchNumber: json['branch_number'] as String?,
        offlineMode: json['offline_mode'] as bool?,
        creditNoteDaysLimit: json['credit_note_days_limit'] as int?,
        checkUpdatePeriod: json['check_update_period'] as int?,
        showTotalSaleToCashier:
            json['show_total_sale_to_cashier'] as bool?,
        autoCameraBarcodeScan:
            json['auto_camera_barcode_scan'] as bool?,
        paymentAdjustmentDisplayMode:
            json['payment_adjustment_display_mode'] as String?,
      );
}

class Branch {
  final int id;
  final String name;
  final bool afipAvailable;
  final bool applyPerIibb;
  final int? perIibbAmount;
  final bool applyPerVat;
  final int? perVatAmount;
  final int? defaultIibbTaxRate;
  final int? provinceId;
  final int? priority;

  const Branch({
    required this.id,
    required this.name,
    required this.afipAvailable,
    required this.applyPerIibb,
    this.perIibbAmount,
    required this.applyPerVat,
    this.perVatAmount,
    this.defaultIibbTaxRate,
    this.provinceId,
    this.priority,
  });

  factory Branch.fromModel(dynamic model) {
    return Branch(
      id: model.branchId ?? 0,
      name: model.name ?? '',
      afipAvailable: model.afipAvailable ?? false,
      applyPerIibb: model.applyPerIibb ?? false,
      perIibbAmount: model.perIibbAmount,
      applyPerVat: model.applyPerVat ?? false,
      perVatAmount: model.perVatAmount,
      defaultIibbTaxRate: model.defaultIibbTaxRate,
      provinceId: model.provinceId,
      priority: model.priority,
    );
  }
}
