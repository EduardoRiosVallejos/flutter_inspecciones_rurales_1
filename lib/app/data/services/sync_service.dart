
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'connectivity_service.dart';

class SyncService extends GetxService {
  final ConnectivityService connectivityService;

  SyncService({
    required this.connectivityService,
  });

  // Indica si existe un proceso de sincronización en curso.
  final RxBool isSyncing = false.obs;

  // Indica si se puede iniciar una sincronización.
  bool get canSync => connectivityService.isConnected.value;

  @override
  void onInit() {
    super.onInit();

    debugPrint('SYNC SERVICE INICIADO');

    Get.log('SyncService iniciado.');
    _listenToConnectivity();
  }

  // Escuchar cambios de conexión e iniciar sincronización automática.
  void _listenToConnectivity() {
    ever<bool>(connectivityService.isConnected, (isConnected) {
      if (isConnected) {
        debugPrint(
          'Se recuperó la conexión. Iniciando sincronización automática.',
        );

        syncPendingWrites().then((_) {
          debugPrint('Sincronización automática completada.');
        }).catchError((error) {
          debugPrint('Error en sincronización automática: $error');
        });
      } else {
        debugPrint('Se perdió la conexión.');
      }
    });
  }

  // Esperar a que Firestore confirme las escrituras pendientes.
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
    } finally {
      isSyncing.value = false;
    }
  }
}
