/// Par de fotos DNI (frente/dorso) para un miembro de sociedad.
class PvsMemberDniDraft {
  final String? fullName;
  final String dniFrontPath;
  final String dniBackPath;

  const PvsMemberDniDraft({
    this.fullName,
    required this.dniFrontPath,
    required this.dniBackPath,
  });
}
