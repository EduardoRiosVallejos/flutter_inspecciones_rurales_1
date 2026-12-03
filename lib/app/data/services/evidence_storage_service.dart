
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class EvidenceStorageService {
  final FirebaseStorage _storage;

  EvidenceStorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  static const int maxFileSize = 5 * 1024 * 1024;

  /// Sube una evidencia a Firebase Storage.
  ///
  /// Si el archivo ya existe en Storage, devuelve su URL
  /// para evitar subirlo nuevamente.
  Future<String> uploadEvidence({
    required File file,
    required String storagePath,
    required String mimeType,
  }) async {
    try {
      // Verificar que el archivo local exista.
      if (!await file.exists()) {
        throw Exception('El archivo local no existe.');
      }

      // Verificar el tamaño del archivo.
      final fileSize = await file.length();

      if (fileSize == 0) {
        throw Exception('El archivo está vacío.');
      }

      if (fileSize >= maxFileSize) {
        throw Exception(
          'La fotografía debe pesar menos de 5 MB.',
        );
      }

      // Verificar el formato de la imagen.
      const allowedMimeTypes = [
        'image/jpeg',
        'image/png',
      ];

      if (!allowedMimeTypes.contains(mimeType)) {
        throw Exception('Formato de imagen no permitido.');
      }

      // Obtener la referencia del archivo en Storage.
      final storageReference = _storage.ref().child(storagePath);

      // Comprobar si la evidencia ya existe.
      try {
        await storageReference.getMetadata();

        final existingDownloadUrl =
            await storageReference.getDownloadURL();

        debugPrint(
          'EVIDENCIA YA EXISTE EN STORAGE: $storagePath',
        );

        return existingDownloadUrl;
      } on FirebaseException catch (e) {
        // Si no existe, continuamos con la subida.
        if (e.code != 'object-not-found') {
          rethrow;
        }
      }

      // Configurar los metadatos del archivo.
      final metadata = SettableMetadata(
        contentType: mimeType,
      );

      // Subir el archivo.
      final uploadTask = await storageReference.putFile(
        file,
        metadata,
      );

      // Obtener la URL de descarga.
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      debugPrint('EVIDENCIA SUBIDA: $storagePath');

      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint(
        'ERROR FIREBASE STORAGE: ${e.code} - ${e.message}',
      );

      rethrow;
    } catch (e) {
      debugPrint('ERROR AL SUBIR EVIDENCIA: $e');

      rethrow;
    }
  }

  /// Elimina una evidencia de Firebase Storage.
  ///
  /// Si el archivo ya no existe, considera la operación
  /// completada para permitir que la sincronización continúe.
  Future<void> deleteEvidence({
    required String storagePath,
  }) async {
    try {
      final storageReference = _storage.ref().child(storagePath);

      await storageReference.delete();

      debugPrint('EVIDENCIA ELIMINADA: $storagePath');
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') {
        debugPrint(
          'EVIDENCIA YA NO EXISTE EN STORAGE: $storagePath',
        );

        return;
      }

      debugPrint(
        'ERROR AL ELIMINAR EVIDENCIA: '
        '${e.code} - ${e.message}',
      );

      rethrow;
    } catch (e) {
      debugPrint('ERROR AL ELIMINAR EVIDENCIA: $e');

      rethrow;
    }
  }
}
