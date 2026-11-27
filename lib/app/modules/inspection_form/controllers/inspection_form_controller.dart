
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/permission_service.dart';
import '../../../data/services/location_service.dart';
import '../../../data/models/inspection_model.dart';
import '../../../data/repositories/inspection_repository.dart';
import 'package:permission_handler/permission_handler.dart';

class InspectionFormController extends GetxController {
  final InspectionRepository _inspectionRepository;
  final PermissionService _permissionService;
  final LocationService _locationService;

  InspectionFormController({
    required InspectionRepository inspectionRepository,
    required PermissionService permissionService,
    required LocationService locationService,
  })  : _inspectionRepository = inspectionRepository,
        _permissionService = permissionService,
        _locationService = locationService;

  final formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final typeController = TextEditingController();
  final descriptionController = TextEditingController();
  final observationsController = TextEditingController();

  final RxBool isLoading = false.obs;
  final RxBool isGettingLocation = false.obs;

  final Rxn<double> latitude = Rxn<double>();
  final Rxn<double> longitude = Rxn<double>();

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

      debugPrint('SOLICITUD DE GUARDADO INICIADA');

      // Firestore conserva la escritura local y gestiona
      // su sincronización cuando vuelve Internet.
      _inspectionRepository.createInspection(inspection);

      debugPrint('SOLICITUD DE GUARDADO ENVIADA');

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
