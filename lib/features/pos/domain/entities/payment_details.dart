class PaymentDetails {
  final String? transferId;
  final String? bankId;
  final String? checkNumber;
  final String? accountOwner;
  final String? verificationId;
  final String? orderId;

  const PaymentDetails({
    this.transferId,
    this.bankId,
    this.checkNumber,
    this.accountOwner,
    this.verificationId,
    this.orderId,
  });

  factory PaymentDetails.empty() => const PaymentDetails();

  factory PaymentDetails.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) {
      return PaymentDetails.empty();
    }
    final orderId = json['order_id'] ??
        json['orderId'] ??
        json['qr_id'] ??
        json['qrId'];
    return PaymentDetails(
      transferId: json['transfer_id']?.toString(),
      bankId: json['bank_id']?.toString(),
      checkNumber: json['check_number']?.toString(),
      accountOwner: json['account_owner']?.toString(),
      verificationId: json['verification_id']?.toString(),
      orderId: orderId?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (transferId != null) map['transfer_id'] = transferId;
    if (bankId != null) map['bank_id'] = bankId;
    if (checkNumber != null) map['check_number'] = checkNumber;
    if (accountOwner != null) map['account_owner'] = accountOwner;
    if (verificationId != null) map['verification_id'] = verificationId;
    if (orderId != null) map['order_id'] = orderId;
    return map;
  }
}
