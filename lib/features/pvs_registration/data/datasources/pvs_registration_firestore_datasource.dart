import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:punto_venta_app/features/pvs_registration/domain/entities/pvs_existing_registration.dart';

abstract class PvsRegistrationFirestoreDataSource {
  String newRegistrationId(String enterpriseId);

  Future<String> createRegistration({
    required String enterpriseId,
    required String registrationId,
    required Map<String, dynamic> data,
  });

  /// Última solicitud de alta de la empresa, o `null` si no hay ninguna.
  Future<PvsExistingRegistration?> getLatestRegistration(String enterpriseId);

  Future<void> deleteRegistration({
    required String enterpriseId,
    required String registrationId,
  });
}

class PvsRegistrationFirestoreDataSourceImpl
    implements PvsRegistrationFirestoreDataSource {
  final FirebaseFirestore _firestore;

  PvsRegistrationFirestoreDataSourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String enterpriseId) {
    return _firestore
        .collection('pointOfSale')
        .doc(enterpriseId)
        .collection('pvsAccountRegistrations');
  }

  @override
  String newRegistrationId(String enterpriseId) {
    return _collection(enterpriseId).doc().id;
  }

  @override
  Future<String> createRegistration({
    required String enterpriseId,
    required String registrationId,
    required Map<String, dynamic> data,
  }) async {
    final docRef = _collection(enterpriseId).doc(registrationId);
    await docRef.set({
      ...data,
      'id': registrationId,
      'enterpriseId': enterpriseId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'status': 'pending',
    });
    return registrationId;
  }

  @override
  Future<PvsExistingRegistration?> getLatestRegistration(
    String enterpriseId,
  ) async {
    QuerySnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _collection(enterpriseId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) return _fromDoc(snap.docs.first);
    } catch (_) {
      // Sin índice / createdAt pendiente: leemos y elegimos en cliente.
    }

    snap = await _collection(enterpriseId).limit(20).get();
    if (snap.docs.isEmpty) return null;

    final parsed = snap.docs.map(_fromDoc).toList()
      ..sort((a, b) {
        final aAt = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bAt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bAt.compareTo(aAt);
      });
    return parsed.first;
  }

  @override
  Future<void> deleteRegistration({
    required String enterpriseId,
    required String registrationId,
  }) async {
    await _collection(enterpriseId).doc(registrationId).delete();
  }

  PvsExistingRegistration _fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final id = (data['id'] as String?)?.trim().isNotEmpty == true
        ? data['id'] as String
        : doc.id;
    final storageFolder = (data['storageFolder'] as String?)?.trim();
    return PvsExistingRegistration(
      id: id,
      status: (data['status'] as String?)?.trim().isNotEmpty == true
          ? data['status'] as String
          : 'pending',
      createdAt: _parseDate(data['createdAt']),
      fantasyName: data['fantasyName'] as String?,
      accountType: data['accountType'] as String?,
      storageFolder: (storageFolder != null && storageFolder.isNotEmpty)
          ? storageFolder
          : null,
    );
  }

  DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw);
    }
    return null;
  }
}
