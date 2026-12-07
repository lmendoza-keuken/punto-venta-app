import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';

abstract class PvsRegistrationEvent extends Equatable {
  const PvsRegistrationEvent();

  @override
  List<Object?> get props => [];
}

class PreloadPvsRegistrationFiscalDataRequested extends PvsRegistrationEvent {
  const PreloadPvsRegistrationFiscalDataRequested();
}

class SubmitPvsRegistrationRequested extends PvsRegistrationEvent {
  final PvsRegistrationDraft draft;

  const SubmitPvsRegistrationRequested(this.draft);

  @override
  List<Object?> get props => [draft];
}

class ClearPvsRegistrationSubmitError extends PvsRegistrationEvent {
  const ClearPvsRegistrationSubmitError();
}

/// Abre el wizard para una nueva alta sin borrar la solicitud existente.
class StartNewPvsRegistrationRequested extends PvsRegistrationEvent {
  const StartNewPvsRegistrationRequested();
}

/// Cancela una nueva alta y vuelve a la vista de estado de la solicitud previa.
class CancelNewPvsRegistrationRequested extends PvsRegistrationEvent {
  const CancelNewPvsRegistrationRequested();
}

/// Debug: elimina solicitud en Firestore + Storage y reabre el wizard.
class DebugClearPvsRegistrationRequested extends PvsRegistrationEvent {
  final PvsExistingRegistration registration;

  const DebugClearPvsRegistrationRequested(this.registration);

  @override
  List<Object?> get props => [registration];
}
