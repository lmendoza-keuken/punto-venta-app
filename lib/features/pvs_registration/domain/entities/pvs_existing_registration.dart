/// Solicitud de alta PVS ya persistida en Firestore.
class PvsExistingRegistration {
  const PvsExistingRegistration({
    required this.id,
    required this.status,
    this.createdAt,
    this.fantasyName,
    this.accountType,
    this.storageFolder,
  });

  final String id;
  final String status;
  final DateTime? createdAt;
  final String? fantasyName;
  final String? accountType;

  /// Prefijo Storage: `{enterpriseId}/pvs_account_registrations/{id}`.
  final String? storageFolder;

  bool get isPending => status.toLowerCase() == 'pending';

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'En revisión';
      case 'approved':
      case 'active':
        return 'Aprobada';
      case 'rejected':
        return 'Rechazada';
      default:
        return status;
    }
  }
}
