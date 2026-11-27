
import 'package:get/get.dart';

import '../../../data/providers/inspection_provider.dart';
import '../../../data/repositories/inspection_repository.dart';
import '../../../data/services/permission_service.dart';
import '../../../data/services/location_service.dart';
import '../controllers/inspection_form_controller.dart';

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

    Get.lazyPut<InspectionFormController>(
      () => InspectionFormController(
        inspectionRepository: Get.find<InspectionRepository>(),
        permissionService: Get.find<PermissionService>(),
        locationService: Get.find<LocationService>(),
      ),
    );
  }
}
