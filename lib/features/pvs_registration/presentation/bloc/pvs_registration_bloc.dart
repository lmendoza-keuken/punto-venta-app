import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/delete_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/get_latest_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/preload_pvs_registration_fiscal_data_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/submit_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_event.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_state.dart';

class PvsRegistrationBloc
    extends Bloc<PvsRegistrationEvent, PvsRegistrationState> {
  final PreloadPvsRegistrationFiscalDataUsecase
      preloadPvsRegistrationFiscalDataUsecase;
  final GetLatestPvsRegistrationUsecase getLatestPvsRegistrationUsecase;
  final SubmitPvsRegistrationUsecase submitPvsRegistrationUsecase;
  final DeletePvsRegistrationUsecase deletePvsRegistrationUsecase;

  PvsRegistrationBloc({
    required this.preloadPvsRegistrationFiscalDataUsecase,
    required this.getLatestPvsRegistrationUsecase,
    required this.submitPvsRegistrationUsecase,
    required this.deletePvsRegistrationUsecase,
  }) : super(const PvsRegistrationInitial()) {
    on<PreloadPvsRegistrationFiscalDataRequested>(_onPreload);
    on<SubmitPvsRegistrationRequested>(_onSubmit);
    on<ClearPvsRegistrationSubmitError>(_onClearSubmitError);
    on<DebugClearPvsRegistrationRequested>(_onDebugClear);
  }

  Future<void> _onPreload(
    PreloadPvsRegistrationFiscalDataRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    emit(const PvsRegistrationPreloading());

    try {
      final existing = await getLatestPvsRegistrationUsecase();
      if (existing != null) {
        emit(PvsRegistrationAlreadySubmitted(existing));
        return;
      }
    } catch (e, st) {
      AppLogger.error(
        'Error al consultar solicitud PVS existente',
        e,
        st,
      );
    }

    final preload = await preloadPvsRegistrationFiscalDataUsecase();
    emit(
      PvsRegistrationReady(
        businessName: preload.businessName,
        ingresosBrutosNumber: preload.ingresosBrutosNumber,
        cuitNumber: preload.cuitNumber,
        email: preload.email,
        address: preload.address,
        preloadNotice: preload.notice,
      ),
    );
  }

  Future<void> _onSubmit(
    SubmitPvsRegistrationRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    final current = state;
    if (current is! PvsRegistrationReady) return;

    emit(current.copyWith(isSubmitting: true, clearSubmitError: true));

    try {
      final registrationId = await submitPvsRegistrationUsecase(event.draft);
      final draft = event.draft;

      // Dispara el dialog; luego queda en "ya enviada" (no volver a Ready).
      emit(PvsRegistrationSubmitSuccess(registrationId));
      emit(
        PvsRegistrationAlreadySubmitted(
          PvsExistingRegistration(
            id: registrationId,
            status: 'pending',
            createdAt: DateTime.now(),
            fantasyName: draft.fantasyName.trim(),
            accountType: draft.accountType.label,
          ),
        ),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error al enviar alta PVS', e, stackTrace);
      emit(
        current.copyWith(
          isSubmitting: false,
          submitError: 'No se pudo enviar la solicitud. Intentá de nuevo.',
        ),
      );
    }
  }

  void _onClearSubmitError(
    ClearPvsRegistrationSubmitError event,
    Emitter<PvsRegistrationState> emit,
  ) {
    final current = state;
    if (current is! PvsRegistrationReady) return;
    emit(current.copyWith(clearSubmitError: true));
  }

  Future<void> _onDebugClear(
    DebugClearPvsRegistrationRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    emit(const PvsRegistrationPreloading());
    try {
      await deletePvsRegistrationUsecase(event.registration);
    } catch (e, st) {
      AppLogger.error('Error al borrar solicitud PVS (debug)', e, st);
      emit(PvsRegistrationAlreadySubmitted(event.registration));
      return;
    }

    // Reabrir wizard (ya no debería haber doc).
    final preload = await preloadPvsRegistrationFiscalDataUsecase();
    emit(
      PvsRegistrationReady(
        businessName: preload.businessName,
        ingresosBrutosNumber: preload.ingresosBrutosNumber,
        cuitNumber: preload.cuitNumber,
        email: preload.email,
        address: preload.address,
        preloadNotice: preload.notice,
      ),
    );
  }
}
