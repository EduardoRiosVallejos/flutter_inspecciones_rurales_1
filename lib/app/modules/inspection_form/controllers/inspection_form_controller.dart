
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/permission_service.dart';
import '../../../data/services/location_service.dart';
import '../../../data/models/inspection_model.dart';
import '../../../data/repositories/inspection_repository.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/repositories/evidence_repository.dart';
import '../../../data/services/evidence_service.dart';
import '../../../data/models/evidence_model.dart';

class InspectionFormController extends GetxController {
  final InspectionRepository _inspectionRepository;
  final PermissionService _permissionService;
  final LocationService _locationService;
  final EvidenceRepository _evidenceRepository;
  final EvidenceService _evidenceService;

InspectionFormController({
  required InspectionRepository inspectionRepository,
  required PermissionService permissionService,
  required LocationService locationService,
  required EvidenceRepository evidenceRepository,
  required EvidenceService evidenceService,
})  : _inspectionRepository = inspectionRepository,
      _permissionService = permissionService,
      _locationService = locationService,
      _evidenceRepository = evidenceRepository,
      _evidenceService = evidenceService;


  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final typeController = TextEditingController();
  final descriptionController = TextEditingController();
  final observationsController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isGettingLocation = false.obs;

  final Rxn<double> latitude = Rxn<double>();
  final Rxn<double> longitude = Rxn<double>();
  // Fotografías seleccionadas para la inspección.
  final RxList<XFile> selectedImages = <XFile>[].obs;

  final RxBool isPickingImage = false.obs;

  static const int maxEvidenceImages = 3;

  // Solicitar permiso y capturar la ubicación actual.
  Future<bool> captureLocation() async {
    if (isGettingLocation.value) {
      return false;
    }

    try {
      isGettingLocation.value = true;

      final permissionStatus =
          await _permissionService.requestLocationPermission();

      if (permissionStatus != PermissionStatus.granted) {
        if (permissionStatus == PermissionStatus.permanentlyDenied ||
            permissionStatus == PermissionStatus.restricted) {
          Get.snackbar(
            'Permiso de ubicación',
            'El permiso está bloqueado. Puedes habilitarlo desde los ajustes de la aplicación.',
          );
        } else {
          Get.snackbar(
            'Permiso denegado',
            'Puedes continuar registrando la inspección sin ubicación.',
          );
        }

        return false;
      }

      final position = await _locationService.getCurrentLocation();

      latitude.value = position.latitude;
      longitude.value = position.longitude;

      Get.snackbar(
        'Ubicación capturada',
        'Las coordenadas se guardaron correctamente.',
      );

      return true;
    } catch (e) {
      debugPrint('Error al obtener ubicación: $e');

      Get.snackbar(
        'Ubicación no disponible',
        'No se pudo obtener la ubicación. Puedes intentarlo nuevamente o continuar sin ella.',
      );

      return false;
    } finally {
      isGettingLocation.value = false;
    }
  }

  // Abrir los ajustes de la aplicación.
  Future<void> openLocationSettings() async {
    await _permissionService.openSettings();
  }
  // Seleccionar o tomar una fotografía.
  Future<void> addEvidence(ImageSource source) async {
    if (selectedImages.length >= maxEvidenceImages) {
      Get.snackbar(
        'Límite alcanzado',
        'Solo puedes agregar 3 fotografías por inspección.',
      );
      return;
    }

    if (isPickingImage.value) return;

    try {
      isPickingImage.value = true;

      final image = await _evidenceService.pickImage(
        source: source,
      );

      if (image == null) return;

      if (selectedImages.length >= maxEvidenceImages) {
        Get.snackbar(
          'Límite alcanzado',
          'Solo puedes agregar 3 fotografías por inspección.',
        );
        return;
      }

      selectedImages.add(image);
    } catch (e) {
      debugPrint('Error al seleccionar fotografía: $e');

      Get.snackbar(
        'Error',
        'No se pudo seleccionar la fotografía.',
      );
    } finally {
      isPickingImage.value = false;
    }
  }

  // Eliminar una fotografía seleccionada.
  void removeEvidence(int index) {
    if (index >= 0 && index < selectedImages.length) {
      selectedImages.removeAt(index);
    }
  }


  // Guardar una fotografía localmente y registrar su evidencia.
  Future<void> saveLocalEvidence({
    required XFile image,
    required String userId,
    required String inspectionId,
  }) async {
    final evidenceId =
        _evidenceRepository.generateEvidenceId(inspectionId);

    // Copiar la fotografía al almacenamiento persistente.
    final savedFile = await _evidenceService.saveImage(
      image: image,
      userId: userId,
      inspectionId: inspectionId,
      evidenceId: evidenceId,
    );

    final fileName = savedFile.path.split('/').last;
    final extension = fileName.split('.').last.toLowerCase();

    final evidence = EvidenceModel(
      id: evidenceId,
      inspectionId: inspectionId,
      userId: userId,
      fileName: fileName,
      storagePath:
          'users/$userId/inspections/$inspectionId/evidences/$fileName',
      downloadUrl: null,
      mimeType: extension == 'png' ? 'image/png' : 'image/jpeg',
      fileSize: await savedFile.length(),
      capturedAt: DateTime.now(),
      uploadStatus: 'pending',
    );

    // Firestore conservará la escritura pendiente sin Internet.
    _evidenceRepository.createEvidence(evidence);

    debugPrint('EVIDENCIA LOCAL GUARDADA: ${savedFile.path}');
    debugPrint('EVIDENCIA PENDIENTE: $evidenceId');
  }


    Future<bool> saveInspection() async {
      debugPrint('INICIO: saveInspection ejecutado');

      // Evitar varios registros por clics repetidos.
      if (isLoading.value) {
        debugPrint('BLOQUEADO: ya existe un guardado en curso');
        return false;
      }

      if (formKey.currentState == null ||
          !formKey.currentState!.validate()) {
        return false;
      }

      final User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        Get.snackbar(
          'Sesión no disponible',
          'Debes iniciar sesión para registrar una inspección.',
        );
        return false;
      }

      try {
        isLoading.value = true;

        final now = DateTime.now();
        final inspectionId =
            _inspectionRepository.generateInspectionId();

        final inspection = InspectionModel(
          id: inspectionId,
          userId: currentUser.uid,
          title: titleController.text.trim(),
          type: typeController.text.trim(),
          description: descriptionController.text.trim(),
          observations: observationsController.text.trim(),
          status: 'open',
          createdAt: now,
          updatedAt: now,
          latitude: latitude.value,
          longitude: longitude.value,
        );

        debugPrint('GUARDANDO: ${inspection.id}');
        debugPrint('LATITUD: ${inspection.latitude}');
        debugPrint('LONGITUD: ${inspection.longitude}');

        // Primero registrar la inspección.
        _inspectionRepository.createInspection(inspection);

        debugPrint('SOLICITUD DE GUARDADO ENVIADA');


// Después guardar las fotografías seleccionadas.
      final imagesToSave = selectedImages.toList();
      int savedEvidenceCount = 0;

      for (final image in imagesToSave) {
        try {
          await saveLocalEvidence(
            image: image,
            userId: currentUser.uid,
            inspectionId: inspectionId,
          );

          savedEvidenceCount++;

          // Quitar únicamente las fotografías guardadas correctamente.
          selectedImages.remove(image);
        } catch (e) {
          debugPrint('ERROR AL GUARDAR UNA EVIDENCIA: $e');
        }
      }

      if (selectedImages.isEmpty) {
        debugPrint('TODAS LAS FOTOGRAFÍAS SE GUARDARON CORRECTAMENTE');
      } else {
        Get.snackbar(
          'Inspección guardada',
          'Algunas fotografías no pudieron guardarse. Puedes volver a intentarlo.',
        );
      }

      debugPrint(
        'INSPECCIÓN GUARDADA CON $savedEvidenceCount '
        'DE ${imagesToSave.length} FOTOGRAFÍAS PROCESADAS',
      );

        return true;
      } catch (e) {
        debugPrint('Error al registrar inspección: $e');

        Get.snackbar(
          'Error',
          'No se pudo iniciar el registro de la inspección.',
        );

        return false;
      } finally {
        debugPrint('FINALIZANDO: se desactiva la carga');
        isLoading.value = false;
      }
    }


  @override
  void onClose() {
    titleController.dispose();
    typeController.dispose();
    descriptionController.dispose();
    observationsController.dispose();

    super.onClose();
  }
}
