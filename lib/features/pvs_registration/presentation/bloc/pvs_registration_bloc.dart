import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:punto_venta_app/core/utils/app_logger.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/delete_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/list_pvs_registrations_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/preload_pvs_registration_fiscal_data_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/usecases/submit_pvs_registration_usecase.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_event.dart';
import 'package:punto_venta_app/features/pvs_registration/presentation/bloc/pvs_registration_state.dart';

class PvsRegistrationBloc
    extends Bloc<PvsRegistrationEvent, PvsRegistrationState> {
  final PreloadPvsRegistrationFiscalDataUsecase
      preloadPvsRegistrationFiscalDataUsecase;
  final ListPvsRegistrationsUsecase listPvsRegistrationsUsecase;
  final SubmitPvsRegistrationUsecase submitPvsRegistrationUsecase;
  final DeletePvsRegistrationUsecase deletePvsRegistrationUsecase;

  PvsRegistrationBloc({
    required this.preloadPvsRegistrationFiscalDataUsecase,
    required this.listPvsRegistrationsUsecase,
    required this.submitPvsRegistrationUsecase,
    required this.deletePvsRegistrationUsecase,
  }) : super(const PvsRegistrationInitial()) {
    on<PreloadPvsRegistrationFiscalDataRequested>(_onPreload);
    on<SubmitPvsRegistrationRequested>(_onSubmit);
    on<ClearPvsRegistrationSubmitError>(_onClearSubmitError);
    on<StartNewPvsRegistrationRequested>(_onStartNew);
    on<CancelNewPvsRegistrationRequested>(_onCancelNew);
    on<DebugClearPvsRegistrationRequested>(_onDebugClear);
  }

  Future<void> _onPreload(
    PreloadPvsRegistrationFiscalDataRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    emit(const PvsRegistrationPreloading());

    try {
      final existing = await listPvsRegistrationsUsecase();
      if (existing.isNotEmpty) {
        emit(PvsRegistrationAlreadySubmitted(existing));
        return;
      }
    } catch (e, st) {
      AppLogger.error(
        'Error al consultar solicitudes PVS existentes',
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

    emit(
      current.copyWith(
        isSubmitting: true,
        uploadProgress: 0,
        clearSubmitError: true,
      ),
    );

    try {
      final registrationId = await submitPvsRegistrationUsecase(
        event.draft,
        onProgress: (progress) {
          if (emit.isDone) return;
          final latest = state;
          if (latest is! PvsRegistrationReady || !latest.isSubmitting) return;
          emit(latest.copyWith(uploadProgress: progress));
        },
      );
      final draft = event.draft;
      final previous = current.previousRegistrations ?? const [];
      final created = PvsExistingRegistration(
        id: registrationId,
        status: 'pending',
        createdAt: DateTime.now(),
        fantasyName: draft.fantasyName.trim(),
        accountType: draft.accountType.label,
      );

      // Dispara el dialog; luego queda en "ya enviada" (no volver a Ready).
      emit(PvsRegistrationSubmitSuccess(registrationId));
      emit(PvsRegistrationAlreadySubmitted([created, ...previous]));
    } catch (e, stackTrace) {
      AppLogger.error('Error al enviar alta PVS', e, stackTrace);
      emit(
        current.copyWith(
          isSubmitting: false,
          uploadProgress: 0,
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

  Future<void> _onStartNew(
    StartNewPvsRegistrationRequested event,
    Emitter<PvsRegistrationState> emit,
  ) async {
    final previous = state is PvsRegistrationAlreadySubmitted
        ? (state as PvsRegistrationAlreadySubmitted).registrations
        : null;

    emit(const PvsRegistrationPreloading());
    final preload = await preloadPvsRegistrationFiscalDataUsecase();
    emit(
      PvsRegistrationReady(
        businessName: preload.businessName,
        ingresosBrutosNumber: preload.ingresosBrutosNumber,
        cuitNumber: preload.cuitNumber,
        email: preload.email,
        address: preload.address,
        preloadNotice: preload.notice,
        previousRegistrations: previous,
      ),
    );
  }

  void _onCancelNew(
    CancelNewPvsRegistrationRequested event,
    Emitter<PvsRegistrationState> emit,
  ) {
    final current = state;
    if (current is! PvsRegistrationReady) return;
    final previous = current.previousRegistrations;
    if (previous == null || previous.isEmpty) return;
    emit(PvsRegistrationAlreadySubmitted(previous));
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
      try {
        final remaining = await listPvsRegistrationsUsecase();
        if (remaining.isNotEmpty) {
          emit(PvsRegistrationAlreadySubmitted(remaining));
          return;
        }
      } catch (_) {}
      emit(PvsRegistrationAlreadySubmitted([event.registration]));
      return;
    }

    final remaining = await listPvsRegistrationsUsecase();
    if (remaining.isNotEmpty) {
      emit(PvsRegistrationAlreadySubmitted(remaining));
      return;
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
}
