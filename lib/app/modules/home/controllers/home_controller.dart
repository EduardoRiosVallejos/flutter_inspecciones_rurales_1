
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../auth/controllers/auth_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../data/services/sync_service.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/models/inspection_model.dart';

class HomeController extends GetxController {
  final AuthController _authController;
  final SyncService _syncService;
  final InspectionRepository _inspectionRepository;

  HomeController({
    required AuthController authController,
    required SyncService syncService,
    required InspectionRepository inspectionRepository,
  })  : _authController = authController,
        _syncService = syncService,
        _inspectionRepository = inspectionRepository;

  // Estado de sincronización.
  bool get isSyncing => _syncService.isSyncing.value;

  // Contadores reactivos del Home.
  final RxInt inspectionsCount = 0.obs;
  final RxInt pendingInspectionsCount = 0.obs;

  // Suscripción a las inspecciones de Firestore.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _inspectionsSubscription;

  // Elemento seleccionado en la navegación principal.
  final RxInt selectedIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadInspectionCounters();
  }

  // Escuchar inspecciones y actualizar los contadores.
  void loadInspectionCounters() {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      inspectionsCount.value = 0;
      pendingInspectionsCount.value = 0;
      return;
    }

    _inspectionsSubscription?.cancel();

    _inspectionsSubscription = _inspectionRepository
        .watchUserInspectionsWithMetadata(currentUser.uid)
        .listen(
      (snapshot) {
        // Total de inspecciones del usuario.
        inspectionsCount.value = snapshot.docs
    .where((document) {
      final inspection = InspectionModel.fromFirestore(
        document.data(),
        document.id,
      );

      return !inspection.isPendingDelete;
    })
    .length;

        // Inspecciones con escrituras pendientes.
        pendingInspectionsCount.value = snapshot.docs
            .where((document) =>
                document.metadata.hasPendingWrites)
            .length;
      },
      onError: (error) {
        Get.snackbar(
          'Error',
          'No se pudieron actualizar los contadores.',
        );
      },
    );
  }

  // Cambiar sección seleccionada.
  void changeSection(int index) {
    selectedIndex.value = index;
  }

  // Abrir perfil.
  void openProfile() {
    Get.toNamed(AppRoutes.profile);
  }

  // Abrir formulario de nueva inspección.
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

  // Cerrar sesión.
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

  @override
  void onClose() {
    _inspectionsSubscription?.cancel();
    super.onClose();
  }
}
