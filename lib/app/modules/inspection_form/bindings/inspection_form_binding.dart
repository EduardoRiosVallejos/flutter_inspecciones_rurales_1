
import 'package:get/get.dart';

import '../../../data/providers/inspection_provider.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/services/permission_service.dart';
import '../../../data/services/location_service.dart';
import '../controllers/inspection_form_controller.dart';
import '../../../data/providers/evidence_provider.dart';
import '../../../data/repositories/evidence_repository.dart';
import '../../../data/services/evidence_service.dart';
import '../../../data/services/evidence_storage_service.dart';

class InspectionFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<InspectionProvider>(
      () => InspectionProvider(),
    );

    Get.lazyPut<InspectionRepository>(
      () => InspectionRepository(
        inspectionProvider: Get.find<InspectionProvider>(),
      ),
    );

    Get.lazyPut<PermissionService>(
      () => PermissionService(),
    );

    Get.lazyPut<LocationService>(
      () => LocationService(),
    );

    // Registrar el proveedor de evidencias.
    Get.lazyPut<EvidenceProvider>(
      () => EvidenceProvider(),
    );

    // Registrar el repositorio de evidencias.
    Get.lazyPut<EvidenceRepository>(
      () => EvidenceRepository(
        evidenceProvider: Get.find<EvidenceProvider>(),
      ),
    );

    // Registrar el servicio de evidencias.
    Get.lazyPut<EvidenceService>(
      () => EvidenceService(),
    );

    // Registrar el servicio de almacenamiento en Firebase Storage.
    Get.lazyPut<EvidenceStorageService>(
      () => EvidenceStorageService(),
    );

    Get.lazyPut<InspectionFormController>(
      () => InspectionFormController(
        inspectionRepository: Get.find<InspectionRepository>(),
        permissionService: Get.find<PermissionService>(),
        locationService: Get.find<LocationService>(),
        evidenceRepository: Get.find<EvidenceRepository>(),
        evidenceService: Get.find<EvidenceService>(),
      ),
    );
  }
}
