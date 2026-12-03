import 'dart:io';

import 'package:get/get.dart';

import '../../../data/models/inspection_model.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/repositories/evidence_repository.dart';
import '../../../data/services/evidence_service.dart';
import '../../../data/services/sync_service.dart';

class InspectionDetailController extends GetxController {
  final InspectionRepository inspectionRepository;
  final EvidenceRepository evidenceRepository;
  final EvidenceService evidenceService;

  InspectionDetailController({
    required this.inspectionRepository,
    required this.evidenceRepository,
    required this.evidenceService,
  });

  final Rxn<InspectionModel> inspection = Rxn<InspectionModel>();
  final RxBool isLoading = true.obs;
  final RxBool isLoadingEvidences = false.obs;
  final RxString errorMessage = ''.obs;
  final RxString evidenceErrorMessage = ''.obs;

  final RxList<File> evidenceImages = <File>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadInspection();
  }

  Future<void> loadInspection() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final inspectionId = Get.arguments as String;

      final result =
          await inspectionRepository.getInspection(inspectionId);

      if (result == null) {
        errorMessage.value = 'No se encontró la inspección.';
        return;
      }

      inspection.value = result;

      await loadInspectionEvidences(result.id);
    } catch (error) {
      errorMessage.value =
          'No fue posible cargar la inspección.';
    } finally {
      isLoading.value = false;
    }
  }

  // Recuperar las fotografías almacenadas localmente.
  Future<void> loadInspectionEvidences(String inspectionId) async {
    try {
      isLoadingEvidences.value = true;
      evidenceErrorMessage.value = '';
      evidenceImages.clear();

      final evidences =
          await evidenceRepository.getInspectionEvidences(
        inspectionId,
      );

      for (final evidence in evidences) {
        final file = await evidenceService.getLocalImage(
          userId: evidence.userId,
          inspectionId: evidence.inspectionId,
          fileName: evidence.fileName,
        );

        if (await file.exists()) {
          evidenceImages.add(file);
        }
      }
    } catch (error) {
      evidenceErrorMessage.value =
          'No fue posible recuperar las fotografías.';
    } finally {
      isLoadingEvidences.value = false;
    }
  }

  // Marcar la inspección como pendiente de eliminación.

Future<void> deleteInspection() async {
  final currentInspection = inspection.value;

  if (currentInspection == null) return;

  try {
    // Marcar primero la inspección como pendiente.
    await inspectionRepository.markInspectionPendingDelete(
      currentInspection.id,
    );

    Get.snackbar(
      'Eliminación pendiente',
      'La inspección se marcó para eliminarse.',
      duration: const Duration(seconds: 3),
    );

    // Iniciar la sincronización inmediatamente si hay conexión.
    try {
      final syncService = Get.find<SyncService>();

      if (syncService.canSync && !syncService.isSyncing.value) {
        await syncService.syncPendingWrites();
      } else if (!syncService.canSync) {
        Get.snackbar(
          'Sin conexión',
          'La inspección se eliminará cuando vuelva la conexión.',
        );
      }
    } catch (syncError) {
      Get.snackbar(
        'Sincronización pendiente',
        'La inspección se intentará eliminar nuevamente.',
      );

      // El error se conserva en consola para diagnóstico.
      print('ERROR AL SINCRONIZAR EL BORRADO: $syncError');
    }
  } catch (error) {
    Get.snackbar(
      'Error',
      'No se pudo marcar la inspección para eliminar.',
      duration: const Duration(seconds: 4),
    );
  }
}

}