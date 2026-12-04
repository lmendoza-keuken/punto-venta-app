import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;

abstract class PvsRegistrationStorageDataSource {
  Future<String> uploadFile({
    required String storagePath,
    required String localPath,
    required String contentType,
  });
}

class PvsRegistrationStorageDataSourceImpl
    implements PvsRegistrationStorageDataSource {
  final FirebaseStorage _storage;

  PvsRegistrationStorageDataSourceImpl({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  @override
  Future<String> uploadFile({
    required String storagePath,
    required String localPath,
    required String contentType,
  }) async {
    final file = File(localPath);
    if (!await file.exists()) {
      throw StateError('Archivo local inexistente: $localPath');
    }

    final ref = _storage.ref().child(storagePath);
    await ref.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );
    return ref.getDownloadURL();
  }

  static String contentTypeForPath(String localPath) {
    final ext = p.extension(localPath).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.pdf':
        return 'application/pdf';
      case '.jpg':
      case '.jpeg':
      default:
        return 'image/jpeg';
    }
  }

  static String fileExtension(String localPath, {String fallback = 'bin'}) {
    final ext = p.extension(localPath);
    if (ext.isEmpty) return fallback;
    return ext.replaceFirst('.', '');
  }
}
