import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/inspection_model.dart';
import '../../../data/repositories/inspection_repository.dart';

class InspectionListController extends GetxController {
  final InspectionRepository inspectionRepository;

  InspectionListController({
    required this.inspectionRepository,
  });

  // Lista reactiva de inspecciones.
  final RxList<InspectionModel> inspections =
      <InspectionModel>[].obs;

  // Texto de búsqueda por título y tipo.
  final RxString titleFilter = ''.obs;
  final RxString typeFilter = ''.obs;

  // Controladores de los campos de búsqueda.
  final TextEditingController titleSearchController =
      TextEditingController();

  final TextEditingController typeSearchController =
      TextEditingController();

  // Rango de fechas seleccionado.
  final Rxn<DateTime> startDateFilter = Rxn<DateTime>();
  final Rxn<DateTime> endDateFilter = Rxn<DateTime>();

  // Lista de inspecciones después de aplicar los filtros.
  final RxList<InspectionModel> filteredInspections =
      <InspectionModel>[].obs;

  // Estado de carga.
  final RxBool isLoading = true.obs;

  // Mensaje de error.
  final RxString errorMessage = ''.obs;

  // Metadatos de diagnóstico Offline First.
  final RxBool isFromCache = false.obs;
  final RxBool hasPendingWrites = false.obs;
  final RxInt pendingInspectionsCount = 0.obs;

  // IDs de inspecciones con cambios pendientes.
  final RxSet<String> pendingInspectionIds = <String>{}.obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    loadInspections();
  }

  // Escuchar inspecciones y metadatos de Firestore.
  void loadInspections() {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      errorMessage.value =
          'No hay una sesión de usuario activa.';
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = '';

    _subscription?.cancel();

    _subscription = inspectionRepository
        .watchUserInspectionsWithMetadata(currentUser.uid)
        .listen(
      (snapshot) {
        // Actualizar la lista de inspecciones excluyendo pendientes de eliminación.
        inspections.assignAll(
          snapshot.docs
              .map(
                (document) => InspectionModel.fromFirestore(
                  document.data(),
                  document.id,
                ),
              )
              .where((inspection) => !inspection.isPendingDelete),
        );

        // Actualizar resultados del historial.
        applyFilters();

        // Consultar si los datos vienen de la caché.
        isFromCache.value = snapshot.metadata.isFromCache;

        // Consultar si existen escrituras pendientes.
        hasPendingWrites.value =
            snapshot.metadata.hasPendingWrites;

        // Identificar las inspecciones con escrituras pendientes.
        final pendingIds = snapshot.docs
            .where((document) => document.metadata.hasPendingWrites)
            .map((document) => document.id)
            .toSet();

        pendingInspectionIds.assignAll(pendingIds);

        pendingInspectionsCount.value = pendingIds.length;

        isLoading.value = false;
        errorMessage.value = '';
      },
      onError: (error) {
        errorMessage.value =
            'No se pudieron cargar las inspecciones.';
        isLoading.value = false;
      },
    );
  }

  // Aplicar filtros de búsqueda al historial.
  void applyFilters() {
    final title = titleFilter.value.trim().toLowerCase();
    final type = typeFilter.value.trim().toLowerCase();

    filteredInspections.assignAll(
      inspections.where((inspection) {
        final matchesTitle =
            inspection.title.toLowerCase().contains(title);

        final matchesType =
            inspection.type.toLowerCase().contains(type);

        final inspectionDate = inspection.createdAt;

        final matchesStartDate =
            startDateFilter.value == null ||
                !inspectionDate.isBefore(
                  DateTime(
                    startDateFilter.value!.year,
                    startDateFilter.value!.month,
                    startDateFilter.value!.day,
                  ),
                );

        final matchesEndDate =
            endDateFilter.value == null ||
                inspectionDate.isBefore(
                  DateTime(
                    endDateFilter.value!.year,
                    endDateFilter.value!.month,
                    endDateFilter.value!.day + 1,
                  ),
                );

        return matchesTitle &&
            matchesType &&
            matchesStartDate &&
            matchesEndDate;
      }).toList(),
    );
  }

  // Actualizar búsqueda por título.
  void updateTitleFilter(String value) {
    titleFilter.value = value;
    applyFilters();
  }

  // Actualizar búsqueda por tipo.
  void updateTypeFilter(String value) {
    typeFilter.value = value;
    applyFilters();
  }

  // Seleccionar fecha inicial.
  void updateStartDate(DateTime? date) {
    startDateFilter.value = date;
    applyFilters();
  }

  // Seleccionar fecha final.
  void updateEndDate(DateTime? date) {
    endDateFilter.value = date;
    applyFilters();
  }

  // Limpiar todos los filtros.
  void clearFilters() {
    titleSearchController.clear();
    typeSearchController.clear();

    titleFilter.value = '';
    typeFilter.value = '';
    startDateFilter.value = null;
    endDateFilter.value = null;

    applyFilters();
  }

  @override
  void onClose() {
    _subscription?.cancel();

    titleSearchController.dispose();
    typeSearchController.dispose();

    super.onClose();
  }
}