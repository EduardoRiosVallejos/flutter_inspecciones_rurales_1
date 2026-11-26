
import 'package:get/get.dart';

import '../../auth/controllers/auth_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../data/services/sync_service.dart';

class HomeController extends GetxController {
  final AuthController _authController;
  final SyncService _syncService;
// Consultar si hay una sincronización en curso.
  bool get isSyncing => _syncService.isSyncing.value;

  HomeController({
    required AuthController authController,
    required SyncService syncService,
  })  : _authController = authController,
        _syncService = syncService;

  // Elemento seleccionado en la navegación principal
  final RxInt selectedIndex = 0.obs;

  // Cambiar sección seleccionada
  void changeSection(int index) {
    selectedIndex.value = index;
  }

  // Abrir perfil
  void openProfile() {
    Get.toNamed(AppRoutes.profile);
  }

  // Abrir formulario de nueva inspección
  void openInspectionForm() {
    Get.toNamed(AppRoutes.inspectionForm);
  }

  // Abrir historial de inspecciones.
  void openInspectionList() {
    Get.toNamed(AppRoutes.inspections);
  }

  // Sincronizar las escrituras pendientes de Firestore.
  Future<void> syncNow() async {
    if (!_syncService.canSync) {
      Get.snackbar(
        'Sin conexión',
        'Conéctate a Internet para sincronizar.',
      );
      return;
    }

    if (_syncService.isSyncing.value) {
      return;
    }

    try {
      await _syncService.syncPendingWrites();

      Get.snackbar(
        'Sincronización completada',
        'Firestore confirmó las escrituras pendientes.',
      );
    } catch (error) {
      Get.snackbar(
        'Error de sincronización',
        'No se pudo completar la sincronización. Inténtalo nuevamente.',
      );
    }
  }
  // Cerrar sesión
  Future<void> logout() async {
    final result = await _authController.logout();

    if (result) {
      Get.snackbar(
        'Sesión cerrada',
        'Has cerrado sesión correctamente.',
      );

      Get.offAllNamed(AppRoutes.login);
    } else {
      Get.snackbar(
        'Error',
        _authController.errorMessage.value,
      );
    }
  }
}
