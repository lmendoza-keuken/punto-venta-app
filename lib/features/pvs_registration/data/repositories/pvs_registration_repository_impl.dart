import 'dart:io';

import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_firestore_datasource.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_storage_datasource.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_account_type.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_registration_draft.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/repositories/pvs_registration_repository.dart';

class PvsRegistrationRepositoryImpl implements PvsRegistrationRepository {
  final PvsRegistrationStorageDataSource storageDataSource;
  final PvsRegistrationFirestoreDataSource firestoreDataSource;
  final AuthLocalDataSource authLocalDataSource;

  PvsRegistrationRepositoryImpl({
    required this.storageDataSource,
    required this.firestoreDataSource,
    required this.authLocalDataSource,
  });

  @override
  Future<List<PvsExistingRegistration>> listRegistrations() async {
    final enterprise = await authLocalDataSource.getCachedEnterprise();
    if (enterprise == null) return const [];
    return firestoreDataSource.listRegistrations(enterprise.id.toString());
  }

  @override
  Future<void> deleteRegistration(PvsExistingRegistration registration) async {
    final enterprise = await authLocalDataSource.getCachedEnterprise();
    if (enterprise == null) {
      throw Exception('No hay empresa en sesión para borrar el alta PVS');
    }
    final enterpriseId = enterprise.id.toString();
    final folder = registration.storageFolder?.trim().isNotEmpty == true
        ? registration.storageFolder!.trim()
        : '$enterpriseId/pvs_account_registrations/${registration.id}';

    try {
      await storageDataSource.deleteFolder(folder);
    } catch (_) {
      // Seguir con el doc aunque Storage falle parcialmente.
    }
    await firestoreDataSource.deleteRegistration(
      enterpriseId: enterpriseId,
      registrationId: registration.id,
    );
  }

  @override
  Future<String> submitRegistration(
    PvsRegistrationDraft draft, {
    void Function(double progress)? onProgress,
  }) async {
    final enterprise = await authLocalDataSource.getCachedEnterprise();
    if (enterprise == null) {
      throw Exception('No hay empresa en sesión para enviar el alta PVS');
    }

    final enterpriseId = enterprise.id.toString();
    final email = draft.email.trim().isNotEmpty
        ? draft.email.trim()
        : await authLocalDataSource.getCachedEmail();
    final user = await authLocalDataSource.getCachedUser();

    final registrationId = firestoreDataSource.newRegistrationId(enterpriseId);
    final basePath = '$enterpriseId/pvs_account_registrations/$registrationId';

    String fileName(String prefix, String localPath, {String fallback = 'bin'}) {
      final ext = PvsRegistrationStorageDataSourceImpl.fileExtension(
        localPath,
        fallback: fallback,
      );
      return '$prefix.$ext';
    }

    final uploadJobs = <({String storageName, String localPath})>[];

    for (var i = 0; i < draft.storefrontPhotoPaths.length; i++) {
      final path = draft.storefrontPhotoPaths[i];
      final ext = PvsRegistrationStorageDataSourceImpl.fileExtension(
        path,
        fallback: 'jpg',
      );
      uploadJobs.add((storageName: 'storefront_$i.$ext', localPath: path));
    }

    if (draft.accountType.requiresSingleDni) {
      uploadJobs.add((
        storageName: fileName('dni_front', draft.dniFrontPath!, fallback: 'jpg'),
        localPath: draft.dniFrontPath!,
      ));
      uploadJobs.add((
        storageName: fileName('dni_back', draft.dniBackPath!, fallback: 'jpg'),
        localPath: draft.dniBackPath!,
      ));
    }

    if (draft.accountType.requiresMemberDnis) {
      for (var i = 0; i < draft.members.length; i++) {
        final member = draft.members[i];
        uploadJobs.add((
          storageName: fileName(
            'member_${i}_dni_front',
            member.dniFrontPath,
            fallback: 'jpg',
          ),
          localPath: member.dniFrontPath,
        ));
        uploadJobs.add((
          storageName: fileName(
            'member_${i}_dni_back',
            member.dniBackPath,
            fallback: 'jpg',
          ),
          localPath: member.dniBackPath,
        ));
      }
    }

    if (draft.requiresCuitUpload) {
      uploadJobs.add((
        storageName: fileName(
          'cuit_certificate',
          draft.cuitCertificatePath!,
          fallback: 'pdf',
        ),
        localPath: draft.cuitCertificatePath!,
      ));
    }
    if (draft.requiresIibbUpload) {
      uploadJobs.add((
        storageName: fileName(
          'iibb_certificate',
          draft.iibbCertificatePath!,
          fallback: 'pdf',
        ),
        localPath: draft.iibbCertificatePath!,
      ));
    }

    if (draft.accountType.requiresSocietyDocs) {
      uploadJobs.add((
        storageName: fileName('estatuto', draft.estatutoPath!, fallback: 'pdf'),
        localPath: draft.estatutoPath!,
      ));
      uploadJobs.add((
        storageName: fileName(
          'acta_directorio',
          draft.actaDirectorioPath!,
          fallback: 'pdf',
        ),
        localPath: draft.actaDirectorioPath!,
      ));
      uploadJobs.add((
        storageName: fileName(
          'designacion_cargos',
          draft.designacionCargosPath!,
          fallback: 'pdf',
        ),
        localPath: draft.designacionCargosPath!,
      ));
      if (draft.poderesPath != null && draft.poderesPath!.isNotEmpty) {
        uploadJobs.add((
          storageName: fileName('poderes', draft.poderesPath!, fallback: 'pdf'),
          localPath: draft.poderesPath!,
        ));
      }
    }

    final fileSizes = <int>[];
    for (final job in uploadJobs) {
      fileSizes.add(await File(job.localPath).length());
    }
    final totalBytes = fileSizes.fold<int>(0, (a, b) => a + b);
    var completedBytes = 0;

    void report(double value) {
      onProgress?.call(value.clamp(0.0, 1.0));
    }

    report(0);

    Future<String> upload(String storageName, String localPath, int fileIndex) {
      final fileSize = fileSizes[fileIndex];
      return storageDataSource.uploadFile(
        storagePath: '$basePath/$storageName',
        localPath: localPath,
        contentType:
            PvsRegistrationStorageDataSourceImpl.contentTypeForPath(localPath),
        onProgress: (fileProgress) {
          if (totalBytes <= 0) return;
          final overall =
              (completedBytes + (fileSize * fileProgress)) / totalBytes;
          // Dejamos el 5% final para el write de Firestore.
          report(overall * 0.95);
        },
      ).then((url) {
        completedBytes += fileSize;
        if (totalBytes > 0) {
          report((completedBytes / totalBytes) * 0.95);
        }
        return url;
      });
    }

    final uploadedUrls = <String>[];
    for (var i = 0; i < uploadJobs.length; i++) {
      final job = uploadJobs[i];
      uploadedUrls.add(await upload(job.storageName, job.localPath, i));
    }

    var urlIndex = 0;
    String nextUrl() => uploadedUrls[urlIndex++];

    final storefrontUrls = <String>[];
    for (var i = 0; i < draft.storefrontPhotoPaths.length; i++) {
      storefrontUrls.add(nextUrl());
    }

    String? dniFrontUrl;
    String? dniBackUrl;
    if (draft.accountType.requiresSingleDni) {
      dniFrontUrl = nextUrl();
      dniBackUrl = nextUrl();
    }

    final membersPayload = <Map<String, dynamic>>[];
    if (draft.accountType.requiresMemberDnis) {
      for (var i = 0; i < draft.members.length; i++) {
        final member = draft.members[i];
        final frontUrl = nextUrl();
        final backUrl = nextUrl();
        membersPayload.add({
          if (member.fullName != null && member.fullName!.trim().isNotEmpty)
            'fullName': member.fullName!.trim(),
          'dniFrontUrl': frontUrl,
          'dniBackUrl': backUrl,
        });
      }
    }

    String? cuitCertificateUrl;
    String? iibbCertificateUrl;
    if (draft.requiresCuitUpload) {
      cuitCertificateUrl = nextUrl();
    }
    if (draft.requiresIibbUpload) {
      iibbCertificateUrl = nextUrl();
    }

    String? estatutoUrl;
    String? actaUrl;
    String? poderesUrl;
    String? designacionUrl;
    if (draft.accountType.requiresSocietyDocs) {
      estatutoUrl = nextUrl();
      actaUrl = nextUrl();
      designacionUrl = nextUrl();
      if (draft.poderesPath != null && draft.poderesPath!.isNotEmpty) {
        poderesUrl = nextUrl();
      }
    }

    report(0.97);
    final id = await firestoreDataSource.createRegistration(
      enterpriseId: enterpriseId,
      registrationId: registrationId,
      data: {
        'accountType': draft.accountType.firestoreValue,
        'fantasyName': draft.fantasyName.trim(),
        'email': email,
        'phone': draft.phone.trim(),
        'address': draft.address.trim(),
        if (draft.latitude != null) 'latitude': draft.latitude,
        if (draft.longitude != null) 'longitude': draft.longitude,
        'storefrontPhotoUrls': storefrontUrls,
        if (storefrontUrls.isNotEmpty)
          'storefrontPhotoUrl': storefrontUrls.first,
        'storageFolder': basePath,
        'enterpriseName': enterprise.name,
        if (draft.businessName != null && draft.businessName!.trim().isNotEmpty)
          'businessName': draft.businessName!.trim(),
        if (draft.cuitNumber != null && draft.cuitNumber!.trim().isNotEmpty)
          'cuitNumber':
              draft.cuitNumber!.replaceAll(RegExp(r'[^0-9]'), ''),
        if (draft.ingresosBrutosNumber != null &&
            draft.ingresosBrutosNumber!.trim().isNotEmpty)
          'ingresosBrutosNumber': draft.ingresosBrutosNumber!.trim(),
        if (dniFrontUrl != null) 'dniFrontUrl': dniFrontUrl,
        if (dniBackUrl != null) 'dniBackUrl': dniBackUrl,
        if (membersPayload.isNotEmpty) 'members': membersPayload,
        if (draft.contactName != null && draft.contactName!.trim().isNotEmpty)
          'contactName': draft.contactName!.trim(),
        if (cuitCertificateUrl != null)
          'cuitCertificateUrl': cuitCertificateUrl,
        if (iibbCertificateUrl != null)
          'ingresosBrutosCertificateUrl': iibbCertificateUrl,
        if (draft.certificateEmissionDate != null)
          'certificateEmissionDate':
              draft.certificateEmissionDate!.toIso8601String(),
        if (estatutoUrl != null) 'estatutoUrl': estatutoUrl,
        if (actaUrl != null) 'actaDirectorioUrl': actaUrl,
        if (poderesUrl != null) 'poderesUrl': poderesUrl,
        if (designacionUrl != null) 'designacionCargosUrl': designacionUrl,
        if (user?.id != null) 'cashierId': user!.id,
        if (user?.name != null) 'cashierName': user!.name,
      },
    );
    report(1);
    return id;
  }
}

extension on PvsRegistrationDraft {
  bool get requiresCuitUpload =>
      accountType.requiresCuitCertificate &&
      cuitCertificatePath != null &&
      cuitCertificatePath!.isNotEmpty;

  bool get requiresIibbUpload =>
      accountType.requiresIibbCertificate &&
      iibbCertificatePath != null &&
      iibbCertificatePath!.isNotEmpty;
}
