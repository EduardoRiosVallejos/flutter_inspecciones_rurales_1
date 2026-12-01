
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

import 'data/providers/inspection_provider.dart';
import 'data/providers/evidence_provider.dart';

import 'data/repositories/inspection_repository.dart';
import 'data/repositories/evidence_repository.dart';

import 'data/services/connectivity_service.dart';
import 'data/services/sync_service.dart';
import 'data/services/evidence_service.dart';
import 'data/services/evidence_sync_service.dart';
import 'data/services/evidence_storage_service.dart';

class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    debugPrint('GLOBAL BINDINGS EJECUTADO');

    // Registrar el servicio de conectividad.
    Get.put<ConnectivityService>(
      ConnectivityService(),
      permanent: true,
    );

    // Crear dependencias independientes para sincronizar evidencias.
    final inspectionProvider = InspectionProvider();
    final evidenceProvider = EvidenceProvider();

    final inspectionRepository = InspectionRepository(
      inspectionProvider: inspectionProvider,
    );

    final evidenceRepository = EvidenceRepository(
      evidenceProvider: evidenceProvider,
    );

    final evidenceService = EvidenceService();
    final evidenceStorageService = EvidenceStorageService();

    // Registrar el servicio de sincronización de evidencias.
    Get.put<EvidenceSyncService>(
      EvidenceSyncService(
        inspectionRepository: inspectionRepository,
        evidenceRepository: evidenceRepository,
        evidenceService: evidenceService,
        evidenceStorageService: evidenceStorageService,
      ),
      permanent: true,
    );

    // Registrar el servicio principal de sincronización.
    Get.put<SyncService>(
      SyncService(
        connectivityService: Get.find<ConnectivityService>(),
        evidenceSyncService: Get.find<EvidenceSyncService>(),
      ),
      permanent: true,
    );
  }
}
