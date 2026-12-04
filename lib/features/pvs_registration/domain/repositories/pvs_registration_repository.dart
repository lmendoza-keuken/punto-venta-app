import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';

abstract class PvsRegistrationRepository {
  Future<String> submitRegistration(PvsRegistrationDraft draft);
}
