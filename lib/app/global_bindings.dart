
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/sync_service.dart';

class GlobalBindings extends Bindings {
  @override
  void dependencies() {
    debugPrint('GLOBAL BINDINGS EJECUTADO');
    // Registrar el servicio de conectividad.
    Get.put<ConnectivityService>(
      ConnectivityService(),
      permanent: true,
    );

    // Registrar el servicio de sincronización.
    Get.put<SyncService>(
      SyncService(
        connectivityService: Get.find<ConnectivityService>(),
      ),
      permanent: true,
    );
  }
}
