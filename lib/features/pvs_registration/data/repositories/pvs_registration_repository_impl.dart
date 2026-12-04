import 'package:punto_venta_app/features/auth/data/datasources/auth_local_datasources.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_firestore_datasource.dart';
import 'package:punto_venta_app/features/pvs_registration/data/datasources/pvs_registration_storage_datasource.dart';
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
  Future<String> submitRegistration(PvsRegistrationDraft draft) async {
    final enterprise = await authLocalDataSource.getCachedEnterprise();
    if (enterprise == null) {
      throw Exception('No hay empresa en sesión para enviar el alta PVS');
    }

    final enterpriseId = enterprise.id.toString();
    final email = await authLocalDataSource.getCachedEmail();
    final user = await authLocalDataSource.getCachedUser();

    final registrationId = firestoreDataSource.newRegistrationId(enterpriseId);
    final basePath = '$enterpriseId/pvs_registrations/$registrationId';

    final photoUrls = <String>[];
    for (var i = 0; i < draft.localPhotoPaths.length; i++) {
      final localPath = draft.localPhotoPaths[i];
      final ext = PvsRegistrationStorageDataSourceImpl.fileExtension(
        localPath,
        fallback: 'jpg',
      );
      final url = await storageDataSource.uploadFile(
        storagePath: '$basePath/local_$i.$ext',
        localPath: localPath,
        contentType:
            PvsRegistrationStorageDataSourceImpl.contentTypeForPath(localPath),
      );
      photoUrls.add(url);
    }

    final iibbExt = PvsRegistrationStorageDataSourceImpl.fileExtension(
      draft.ingresosBrutosCertificatePath,
      fallback: 'pdf',
    );
    final iibbUrl = await storageDataSource.uploadFile(
      storagePath: '$basePath/ingresos_brutos.$iibbExt',
      localPath: draft.ingresosBrutosCertificatePath,
      contentType: PvsRegistrationStorageDataSourceImpl.contentTypeForPath(
        draft.ingresosBrutosCertificatePath,
      ),
    );

    final cuitExt = PvsRegistrationStorageDataSourceImpl.fileExtension(
      draft.cuitCertificatePath,
      fallback: 'pdf',
    );
    final cuitUrl = await storageDataSource.uploadFile(
      storagePath: '$basePath/cuit.$cuitExt',
      localPath: draft.cuitCertificatePath,
      contentType: PvsRegistrationStorageDataSourceImpl.contentTypeForPath(
        draft.cuitCertificatePath,
      ),
    );

    return firestoreDataSource.createRegistration(
      enterpriseId: enterpriseId,
      registrationId: registrationId,
      data: {
        'businessName': draft.businessName,
        'ingresosBrutosNumber': draft.ingresosBrutosNumber,
        'cuitNumber': draft.cuitNumber.replaceAll(RegExp(r'[^0-9]'), ''),
        'localPhotoUrls': photoUrls,
        'ingresosBrutosCertificateUrl': iibbUrl,
        'cuitCertificateUrl': cuitUrl,
        'storageFolder': basePath,
        'enterpriseName': enterprise.name,
        if (email != null) 'email': email,
        if (user?.id != null) 'cashierId': user!.id,
        if (user?.name != null) 'cashierName': user!.name,
      },
    );
  }
}
