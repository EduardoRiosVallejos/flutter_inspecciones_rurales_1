
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../repositories/inspection_repository.dart';
import '../repositories/evidence_repository.dart';
import '../services/evidence_service.dart';
import '../services/evidence_storage_service.dart';

class EvidenceSyncService {
  final InspectionRepository _inspectionRepository;
  final EvidenceRepository _evidenceRepository;
  final EvidenceService _evidenceService;
  final EvidenceStorageService _evidenceStorageService;
  final FirebaseAuth _firebaseAuth;

  EvidenceSyncService({
    required InspectionRepository inspectionRepository,
    required EvidenceRepository evidenceRepository,
    required EvidenceService evidenceService,
    required EvidenceStorageService evidenceStorageService,
    FirebaseAuth? firebaseAuth,
  })  : _inspectionRepository = inspectionRepository,
        _evidenceRepository = evidenceRepository,
        _evidenceService = evidenceService,
        _evidenceStorageService = evidenceStorageService,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  bool _isChecking = false;

  Future<void> checkPendingEvidences() async {
    if (_isChecking) {
      debugPrint('REVISIÓN DE EVIDENCIAS YA EN CURSO');
      return;
    }

    final currentUser = _firebaseAuth.currentUser;

    if (currentUser == null) {
      debugPrint('NO HAY USUARIO AUTENTICADO');
      return;
    }

    _isChecking = true;

    try {
      debugPrint('INICIANDO SINCRONIZACIÓN DE EVIDENCIAS');

      final inspections = await _inspectionRepository
          .getUserInspections(currentUser.uid);

      int pendingCount = 0;
      int uploadedCount = 0;
      int failedCount = 0;
      int missingFilesCount = 0;
      int deletedInspectionsCount = 0;
      int failedDeletionsCount = 0;

      for (final inspection in inspections) {
        // Procesar primero las inspecciones pendientes
        // de eliminación.
        if (inspection.isPendingDelete) {
          debugPrint(
            'PROCESANDO ELIMINACIÓN: ${inspection.id}',
          );

          final deleted = await _processPendingDeletion(
            inspection.id,
            currentUser.uid,
          );

          if (deleted) {
            deletedInspectionsCount++;
          } else {
            failedDeletionsCount++;
          }

          // No intentar subir evidencias de esta inspección.
          continue;
        }

        final evidences = await _evidenceRepository
            .getInspectionEvidences(inspection.id);

        for (final evidence in evidences) {
          if (evidence.uploadStatus != 'pending') {
            continue;
          }

          pendingCount++;

          try {
            final localFile = await _evidenceService.getLocalImage(
              userId: currentUser.uid,
              inspectionId: inspection.id,
              fileName: evidence.fileName,
            );

            final exists = await localFile.exists();

            if (!exists) {
              missingFilesCount++;

              debugPrint(
                'ARCHIVO LOCAL NO ENCONTRADO: ${evidence.id}',
              );

              await _evidenceRepository.updateEvidence(
                evidence.copyWith(
                  lastError: 'No se encontró el archivo local.',
                ),
              );

              continue;
            }

            debugPrint('INICIANDO SUBIDA: ${evidence.id}');

            final downloadUrl =
                await _evidenceStorageService.uploadEvidence(
              file: localFile,
              storagePath: evidence.storagePath,
              mimeType: evidence.mimeType,
            );

            final updatedEvidence = evidence.copyWith(
              downloadUrl: downloadUrl,
              uploadStatus: 'uploaded',
              uploadedAt: DateTime.now(),
              clearLastError: true,
            );

            await _evidenceRepository.updateEvidence(
              updatedEvidence,
            );

            uploadedCount++;

            debugPrint(
              'EVIDENCIA SINCRONIZADA: ${evidence.id}',
            );
          } catch (error) {
            failedCount++;

            debugPrint(
              'ERROR AL SINCRONIZAR ${evidence.id}: $error',
            );

            try {
              await _evidenceRepository.updateEvidence(
                evidence.copyWith(
                  lastError: error.toString(),
                ),
              );
            } catch (updateError) {
              debugPrint(
                'NO SE PUDO GUARDAR EL ERROR EN FIRESTORE: '
                '$updateError',
              );
            }
          }
        }
      }

      debugPrint('SINCRONIZACIÓN DE EVIDENCIAS COMPLETADA');
      debugPrint('EVIDENCIAS PENDIENTES REVISADAS: $pendingCount');
      debugPrint('EVIDENCIAS SUBIDAS: $uploadedCount');
      debugPrint('EVIDENCIAS CON ERROR: $failedCount');
      debugPrint('ARCHIVOS LOCALES FALTANTES: $missingFilesCount');
      debugPrint(
        'INSPECCIONES ELIMINADAS: $deletedInspectionsCount',
      );
      debugPrint(
        'ELIMINACIONES CON ERROR: $failedDeletionsCount',
      );
    } catch (error) {
      debugPrint(
        'ERROR EN SINCRONIZACIÓN DE EVIDENCIAS: $error',
      );
      rethrow;
    } finally {
      _isChecking = false;
    }
  }

  /// Elimina una inspección pendiente y todas sus evidencias.
  ///
  /// Si alguna operación falla, la inspección permanece marcada
  /// para que pueda intentarse nuevamente en otra sincronización.
  Future<bool> _processPendingDeletion(
    String inspectionId,
    String userId,
  ) async {
    try {
      final evidences = await _evidenceRepository
          .getInspectionEvidences(inspectionId);

      final expectedStoragePrefix =
          'users/$userId/inspections/$inspectionId/evidences/';

      // Primero eliminar cada archivo remoto y su documento.
      for (final evidence in evidences) {
        final storagePath = evidence.storagePath;

        // Validar que la ruta corresponda a esta inspección.
        if (!storagePath.startsWith(expectedStoragePrefix) ||
            storagePath.contains('..')) {
          throw Exception(
            'Ruta de Storage no válida para la evidencia '
            '${evidence.id}.',
          );
        }

        await _evidenceStorageService.deleteEvidence(
          storagePath: storagePath,
        );

        await _evidenceRepository.deleteEvidenceDocument(
          inspectionId,
          evidence.id,
        );

        debugPrint(
          'EVIDENCIA ELIMINADA COMPLETAMENTE: ${evidence.id}',
        );
      }

      // Después de eliminar las evidencias remotas,
      // limpiar los archivos guardados en el dispositivo.
      await _evidenceService.deleteLocalEvidenceDirectory(
        userId: userId,
        inspectionId: inspectionId,
      );

      // La inspección se elimina al final.
      await _inspectionRepository.deleteInspection(
        inspectionId,
      );

      debugPrint(
        'INSPECCIÓN ELIMINADA COMPLETAMENTE: $inspectionId',
      );

      return true;
    } catch (error) {
      debugPrint(
        'ERROR AL ELIMINAR INSPECCIÓN $inspectionId: $error',
      );

      // No borrar la inspección si algo falló.
      // Se conservará para volver a intentarlo.
      return false;
    }
  }
}
