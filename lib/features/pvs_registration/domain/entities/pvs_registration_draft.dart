class PvsRegistrationDraft {
  final String businessName;
  final String ingresosBrutosNumber;
  final String cuitNumber;
  final List<String> localPhotoPaths;
  final String ingresosBrutosCertificatePath;
  final String cuitCertificatePath;

  const PvsRegistrationDraft({
    required this.businessName,
    required this.ingresosBrutosNumber,
    required this.cuitNumber,
    required this.localPhotoPaths,
    required this.ingresosBrutosCertificatePath,
    required this.cuitCertificatePath,
  });
}
