import 'dart:async';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;

abstract class PvsRegistrationStorageDataSource {
  Future<String> uploadFile({
    required String storagePath,
    required String localPath,
    required String contentType,
    void Function(double progress)? onProgress,
  });

  /// Borra todos los archivos bajo [folderPath] (y subcarpetas).
  Future<void> deleteFolder(String folderPath);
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
    void Function(double progress)? onProgress,
  }) async {
    final file = File(localPath);
    if (!await file.exists()) {
      throw StateError('Archivo local inexistente: $localPath');
    }

    final ref = _storage.ref().child(storagePath);
    final task = ref.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );

    StreamSubscription<TaskSnapshot>? sub;
    if (onProgress != null) {
      sub = task.snapshotEvents.listen((snap) {
        final total = snap.totalBytes;
        if (total <= 0) return;
        onProgress((snap.bytesTransferred / total).clamp(0.0, 1.0));
      });
    }

    try {
      await task;
      onProgress?.call(1);
    } finally {
      await sub?.cancel();
    }

    return ref.getDownloadURL();
  }

  @override
  Future<void> deleteFolder(String folderPath) async {
    final trimmed = folderPath.trim();
    if (trimmed.isEmpty) return;

    final ref = _storage.ref().child(trimmed);
    await _deleteRefRecursive(ref);
  }

  Future<void> _deleteRefRecursive(Reference ref) async {
    final listed = await ref.listAll();
    for (final item in listed.items) {
      await item.delete();
    }
    for (final prefix in listed.prefixes) {
      await _deleteRefRecursive(prefix);
    }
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
