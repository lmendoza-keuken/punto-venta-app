enum PvsAccountType {
  monotributista,
  responsableInscripto,
  sociedades,
}

extension PvsAccountTypeX on PvsAccountType {
  String get firestoreValue => name;

  String get label {
    switch (this) {
      case PvsAccountType.monotributista:
        return 'Monotributista';
      case PvsAccountType.responsableInscripto:
        return 'Responsable Inscripto';
      case PvsAccountType.sociedades:
        return 'Sociedades';
    }
  }

  /// Flyer de documentación requerida (paso 1).
  String get documentsFlyerAsset {
    switch (this) {
      case PvsAccountType.monotributista:
        return 'assets/images/pvs_registration/docs_monotributista.png';
      case PvsAccountType.responsableInscripto:
        return 'assets/images/pvs_registration/docs_responsable_inscripto.png';
      case PvsAccountType.sociedades:
        return 'assets/images/pvs_registration/docs_sociedades.png';
    }
  }

  bool get requiresCuitCertificate =>
      this == PvsAccountType.monotributista;

  bool get requiresIibbCertificate =>
      this == PvsAccountType.responsableInscripto;

  bool get requiresSocietyDocs => this == PvsAccountType.sociedades;

  bool get requiresSingleDni => this != PvsAccountType.sociedades;

  bool get requiresMemberDnis => this == PvsAccountType.sociedades;
}
