
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class EvidenceStorageService {
  final FirebaseStorage _storage;

  EvidenceStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  static const int maxFileSize = 5 * 1024 * 1024;

  // Subir una fotografía a Firebase Storage.
  Future<String> uploadEvidence({
    required File file,
    required String storagePath,
    required String mimeType,
  }) async {
    try {
      if (!await file.exists()) {
        throw Exception('El archivo local no existe.');
      }

      final fileSize = await file.length();

      if (fileSize == 0 || fileSize >= maxFileSize) {
        throw Exception('La fotografía debe pesar menos de 5 MB.');
      }

      if (!['image/jpeg', 'image/png'].contains(mimeType)) {
        throw Exception('Formato de imagen no permitido.');
      }

      final storageReference = _storage.ref().child(storagePath);

      final metadata = SettableMetadata(
        contentType: mimeType,
      );

      final uploadTask = await storageReference.putFile(
        file,
        metadata,
      );

      final downloadUrl = await uploadTask.ref.getDownloadURL();

      debugPrint('EVIDENCIA SUBIDA: $storagePath');

      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('ERROR FIREBASE STORAGE: ${e.code} - ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('ERROR AL SUBIR EVIDENCIA: $e');
      rethrow;
    }
  }

  // Eliminar una fotografía de Firebase Storage.
  Future<void> deleteEvidence({
    required String storagePath,
  }) async {
    try {
      await _storage.ref().child(storagePath).delete();

      debugPrint('EVIDENCIA ELIMINADA: $storagePath');
    } on FirebaseException catch (e) {
      debugPrint('ERROR AL ELIMINAR EVIDENCIA: ${e.code}');
      rethrow;
    }
  }
}
