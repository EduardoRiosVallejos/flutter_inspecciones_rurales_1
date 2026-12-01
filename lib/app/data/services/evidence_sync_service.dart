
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

      for (final inspection in inspections) {
        final evidences = await _evidenceRepository
            .getInspectionEvidences(inspection.id);

        for (final evidence in evidences) {
          if (evidence.uploadStatus != 'pending') continue;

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

            debugPrint('EVIDENCIA SINCRONIZADA: ${evidence.id}');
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
                'NO SE PUDO GUARDAR EL ERROR EN FIRESTORE: $updateError',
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
    } catch (error) {
      debugPrint('ERROR EN SINCRONIZACIÓN DE EVIDENCIAS: $error');
      rethrow;
    } finally {
      _isChecking = false;
    }
  }
}
