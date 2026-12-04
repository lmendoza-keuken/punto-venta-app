import 'package:equatable/equatable.dart';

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

class PvsRegistrationReady extends PvsRegistrationState {
  final String? businessName;
  final String? ingresosBrutosNumber;
  final String? cuitNumber;
  final String? preloadNotice;
  final bool isSubmitting;
  final String? submitError;

  const PvsRegistrationReady({
    this.businessName,
    this.ingresosBrutosNumber,
    this.cuitNumber,
    this.preloadNotice,
    this.isSubmitting = false,
    this.submitError,
  });

  PvsRegistrationReady copyWith({
    String? businessName,
    String? ingresosBrutosNumber,
    String? cuitNumber,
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
