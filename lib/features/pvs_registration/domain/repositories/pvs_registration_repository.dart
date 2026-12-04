import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';

abstract class PvsRegistrationRepository {
  Future<String> submitRegistration(PvsRegistrationDraft draft);

  Future<PvsExistingRegistration?> getLatestRegistration();

  /// Debug: borra doc Firestore + carpeta Storage de la solicitud.
  Future<void> deleteRegistration(PvsExistingRegistration registration);
}
