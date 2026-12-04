import 'package:equatable/equatable.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';

abstract class PvsRegistrationState extends Equatable {
  const PvsRegistrationState();

  @override
  List<Object?> get props => [];
}

class PvsRegistrationInitial extends PvsRegistrationState {
  const PvsRegistrationInitial();
}

class PvsRegistrationPreloading extends PvsRegistrationState {
  const PvsRegistrationPreloading();
}

/// Ya existe una solicitud de alta para la empresa en sesión.
class PvsRegistrationAlreadySubmitted extends PvsRegistrationState {
  final PvsExistingRegistration registration;

  const PvsRegistrationAlreadySubmitted(this.registration);

  @override
  List<Object?> get props => [registration];
}

class PvsRegistrationReady extends PvsRegistrationState {
  final String? businessName;
  final String? ingresosBrutosNumber;
  final String? cuitNumber;
  final String? email;
  final String? address;
  final String? preloadNotice;
  final bool isSubmitting;
  final String? submitError;

  const PvsRegistrationReady({
    this.businessName,
    this.ingresosBrutosNumber,
    this.cuitNumber,
    this.email,
    this.address,
    this.preloadNotice,
    this.isSubmitting = false,
    this.submitError,
  });

  PvsRegistrationReady copyWith({
    String? businessName,
    String? ingresosBrutosNumber,
    String? cuitNumber,
    String? email,
    String? address,
    String? preloadNotice,
    bool? isSubmitting,
    String? submitError,
    bool clearSubmitError = false,
  }) {
    return PvsRegistrationReady(
      businessName: businessName ?? this.businessName,
      ingresosBrutosNumber:
          ingresosBrutosNumber ?? this.ingresosBrutosNumber,
      cuitNumber: cuitNumber ?? this.cuitNumber,
      email: email ?? this.email,
      address: address ?? this.address,
      preloadNotice: preloadNotice ?? this.preloadNotice,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError:
          clearSubmitError ? null : (submitError ?? this.submitError),
    );
  }

  @override
  List<Object?> get props => [
        businessName,
        ingresosBrutosNumber,
        cuitNumber,
        email,
        address,
        preloadNotice,
        isSubmitting,
        submitError,
      ];
}

class PvsRegistrationSubmitSuccess extends PvsRegistrationState {
  final String registrationId;

  const PvsRegistrationSubmitSuccess(this.registrationId);

  @override
  List<Object?> get props => [registrationId];
}
