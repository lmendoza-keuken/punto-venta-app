import 'package:cloud_firestore/cloud_firestore.dart';

abstract class PvsRegistrationFirestoreDataSource {
  String newRegistrationId(String enterpriseId);

  Future<String> createRegistration({
    required String enterpriseId,
    required String registrationId,
    required Map<String, dynamic> data,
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
        .collection('pvsUserRegistrations');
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
}
