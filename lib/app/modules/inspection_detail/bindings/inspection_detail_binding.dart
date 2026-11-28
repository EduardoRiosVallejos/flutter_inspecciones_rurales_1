
import 'package:get/get.dart';

import '../../../data/providers/evidence_provider.dart';
import '../../../data/repositories/evidence_repository.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/services/evidence_service.dart';
import '../controllers/inspection_detail_controller.dart';

class InspectionDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<EvidenceProvider>(
      () => EvidenceProvider(),
    );

    Get.lazyPut<EvidenceRepository>(
      () => EvidenceRepository(
        evidenceProvider: Get.find<EvidenceProvider>(),
      ),
    );

    Get.lazyPut<EvidenceService>(
      () => EvidenceService(),
    );

    Get.lazyPut<InspectionDetailController>(
      () => InspectionDetailController(
        inspectionRepository: Get.find<InspectionRepository>(),
        evidenceRepository: Get.find<EvidenceRepository>(),
        evidenceService: Get.find<EvidenceService>(),
      ),
    );
  }
}
