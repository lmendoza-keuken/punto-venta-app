import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_member_dni_draft.dart';

class PvsRegistrationDraft {
  final PvsAccountType accountType;
  final String fantasyName;
  final String email;
  final String phone;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? businessName;
  final String? cuitNumber;
  final String? ingresosBrutosNumber;
  /// Fotos del frente del local (1..3).
  final List<String> storefrontPhotoPaths;

  /// Titular (mono / RI).
  final String? dniFrontPath;
  final String? dniBackPath;

  /// Sociedades: DNI de todos los miembros.
  final List<PvsMemberDniDraft> members;
  final String? contactName;

  final String? cuitCertificatePath;
  final String? iibbCertificatePath;
  final DateTime? certificateEmissionDate;

  final String? estatutoPath;
  final String? actaDirectorioPath;
  final String? poderesPath;
  final String? designacionCargosPath;

  const PvsRegistrationDraft({
    required this.accountType,
    required this.fantasyName,
    required this.email,
    required this.phone,
    required this.address,
    required this.storefrontPhotoPaths,
    this.latitude,
    this.longitude,
    this.businessName,
    this.cuitNumber,
    this.ingresosBrutosNumber,
    this.dniFrontPath,
    this.dniBackPath,
    this.members = const [],
    this.contactName,
    this.cuitCertificatePath,
    this.iibbCertificatePath,
    this.certificateEmissionDate,
    this.estatutoPath,
    this.actaDirectorioPath,
    this.poderesPath,
    this.designacionCargosPath,
  });
}
