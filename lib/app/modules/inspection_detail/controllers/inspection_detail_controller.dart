
import 'dart:io';

import 'package:get/get.dart';

import '../../../data/models/inspection_model.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/repositories/evidence_repository.dart';
import '../../../data/services/evidence_service.dart';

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

  // Eliminar la inspección actual.
  void deleteInspection() {
    final currentInspection = inspection.value;

    if (currentInspection == null) return;

    inspectionRepository.deleteInspection(currentInspection.id);

    Get.back();

    Get.snackbar(
      'Inspección eliminada',
      'La solicitud de eliminación se realizó correctamente.',
      duration: const Duration(seconds: 4),
    );
  }
}
