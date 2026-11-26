
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  final Connectivity _connectivity = Connectivity();

  // Estado reactivo de la conexión.
  final RxBool isConnected = false.obs;

  // Escuchar cambios de conectividad.
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  void onInit() {
    super.onInit();

    _checkInitialConnection();

    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        _updateConnectionStatus(results);
      },
    );
  }

  // Consultar la conexión inicial.
  Future<void> _checkInitialConnection() async {
    final results = await _connectivity.checkConnectivity();
    _updateConnectionStatus(results);
  }

  // Actualizar el estado de conexión.
  void _updateConnectionStatus(List<ConnectivityResult> results) {
    isConnected.value = results.any(
      (result) => result != ConnectivityResult.none,
    );
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
