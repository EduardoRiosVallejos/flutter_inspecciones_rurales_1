
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';

import 'connectivity_service.dart';
import 'evidence_sync_service.dart';

class SyncService extends GetxService {
  final ConnectivityService connectivityService;
  final EvidenceSyncService evidenceSyncService;

  SyncService({
    required this.connectivityService,
    required this.evidenceSyncService,
  });

  final RxBool isSyncing = false.obs;

  bool get canSync => connectivityService.isConnected.value;

  @override
  void onInit() {
    super.onInit();

    debugPrint('SYNC SERVICE INICIADO');

    Get.log('SyncService iniciado.');
    _listenToConnectivity();
  }

  void _listenToConnectivity() {
    ever<bool>(connectivityService.isConnected, (isConnected) {
      if (isConnected) {
        debugPrint(
          'Se recuperó la conexión. Iniciando sincronización automática.',
        );

        syncPendingWrites().then((_) {
          debugPrint('SINCRONIZACIÓN AUTOMÁTICA COMPLETADA');
        }).catchError((error) {
          debugPrint('ERROR EN SINCRONIZACIÓN AUTOMÁTICA: $error');
        });
      } else {
        debugPrint('SE PERDIÓ LA CONEXIÓN');
      }
    });
  }

  Future<void> syncPendingWrites() async {
    if (!canSync) {
      throw StateError('No hay conexión de red disponible.');
    }

    if (isSyncing.value) {
      throw StateError('Ya hay una sincronización en curso.');
    }

    isSyncing.value = true;

    try {
      await FirebaseFirestore.instance
          .waitForPendingWrites()
          .timeout(const Duration(seconds: 30));

      debugPrint('ESCRITURAS PENDIENTES DE FIRESTORE CONFIRMADAS');

      await evidenceSyncService.checkPendingEvidences();

      debugPrint('REVISIÓN DE EVIDENCIAS FINALIZADA');
    } finally {
      isSyncing.value = false;
    }
  }
}
