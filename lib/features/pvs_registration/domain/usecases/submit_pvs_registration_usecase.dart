import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';

class SubmitPvsRegistrationUsecase {
  final PvsRegistrationRepository repository;

  SubmitPvsRegistrationUsecase(this.repository);

  Future<String> call(
    PvsRegistrationDraft draft, {
    void Function(double progress)? onProgress,
  }) {
    return repository.submitRegistration(draft, onProgress: onProgress);
  }
}
