import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/inspection_list_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../widgets/sync_status_badge.dart';

class InspectionListView extends GetView<InspectionListController> {
  const InspectionListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis inspecciones'),
        centerTitle: true,
      ),
      body: Obx(() {
        return Column(
          children: [
            // Mostrar diagnóstico solamente cuando el teclado esté cerrado.
            if (MediaQuery.of(context).viewInsets.bottom == 0)
              _buildOfflineDiagnostic(),

            // Filtros del historial.
            _buildHistoryFilters(context),

            // Contenido principal.
            Expanded(
              child: _buildInspectionContent(),
            ),
          ],
        );
      }),
    );
  }

  // Mostrar información de caché y escrituras pendientes.
  Widget _buildOfflineDiagnostic() {
    return Obx(() {
      return Card(
        margin: const EdgeInsets.all(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.storage_outlined),
                  SizedBox(width: 8),
                  Text(
                    'Diagnóstico Offline First',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Origen de datos: ${controller.isFromCache.value ? "Caché local" : "Servidor"}',
              ),
              const SizedBox(height: 6),
              Text(
                'Escrituras pendientes: ${controller.hasPendingWrites.value ? "Sí" : "No"}',
              ),
              const SizedBox(height: 6),
              Text(
                'Inspecciones con cambios pendientes: ${controller.pendingInspectionsCount.value}',
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildHistoryFilters(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      child: ExpansionTile(
        initiallyExpanded: false,
        maintainState: true,
        leading: const Icon(Icons.filter_list),
        title: const Text(
          'Buscar y filtrar',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          TextField(
            controller: controller.titleSearchController,
            decoration: const InputDecoration(
              labelText: 'Título',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            onChanged: controller.updateTitleFilter,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller.typeSearchController,
            decoration: const InputDecoration(
              labelText: 'Tipo',
              prefixIcon: Icon(Icons.category_outlined),
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            onChanged: controller.updateTypeFilter,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Obx(
                  () => OutlinedButton(
                    onPressed: () => _selectStartDate(context),
                    child: Text(
                      controller.startDateFilter.value == null
                          ? 'Desde'
                          : _formatDate(controller.startDateFilter.value!),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Obx(
                  () => OutlinedButton(
                    onPressed: () => _selectEndDate(context),
                    child: Text(
                      controller.endDateFilter.value == null
                          ? 'Hasta'
                          : _formatDate(controller.endDateFilter.value!),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Obx(() {
            if (controller.startDateFilter.value == null &&
                controller.endDateFilter.value == null) {
              return const SizedBox.shrink();
            }

            return Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  controller.updateStartDate(null);
                  controller.updateEndDate(null);
                },
                icon: const Icon(Icons.clear),
                label: const Text('Quitar fechas'),
              ),
            );
          }),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: controller.clearFilters,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Restablecer filtros'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: controller.startDateFilter.value ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (selected == null) return;

    final endDate = controller.endDateFilter.value;

    if (endDate != null && selected.isAfter(endDate)) {
      Get.snackbar(
        'Fecha no válida',
        'La fecha inicial no puede ser posterior a la fecha final.',
      );
      return;
    }

    controller.updateStartDate(selected);
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: controller.endDateFilter.value ??
          controller.startDateFilter.value ??
          DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (selected == null) return;

    final startDate = controller.startDateFilter.value;

    if (startDate != null && selected.isBefore(startDate)) {
      Get.snackbar(
        'Fecha no válida',
        'La fecha final no puede ser anterior a la fecha inicial.',
      );
      return;
    }

    controller.updateEndDate(selected);
  }

  // Construir el listado y sus estados.
  Widget _buildInspectionContent() {
    if (controller.isLoading.value) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (controller.errorMessage.value.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                controller.errorMessage.value,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: controller.loadInspections,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (controller.inspections.isEmpty) {
      return const Center(
        child: Text('No tienes inspecciones registradas.'),
      );
    }

    if (controller.filteredInspections.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay inspecciones que coincidan con los filtros.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: controller.filteredInspections.length,
      itemBuilder: (context, index) {
        final inspection = controller.filteredInspections[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            onTap: () {
              Get.toNamed(
                AppRoutes.inspectionDetail,
                arguments: inspection.id,
              );
            },
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade50,
              child: Icon(
                Icons.assignment_outlined,
                color: Colors.blue.shade700,
              ),
            ),
            title: Text(
              inspection.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tipo: ${inspection.type}'),
                  const SizedBox(height: 4),
                  Text(
                    'Estado: ${_getStatusText(inspection.status)}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Fecha: ${_formatDate(inspection.createdAt)}',
                  ),
                  const SizedBox(height: 8),
                  if (controller.pendingInspectionIds.contains(inspection.id))
                    const SyncStatusBadge(isPending: true)
                  else if (!controller.isFromCache.value)
                    const SyncStatusBadge(isPending: false)
                  else
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_outlined,
                          size: 15,
                          color: Colors.grey,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'En caché',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'open':
        return 'Abierta';
      case 'in_progress':
        return 'En progreso';
      case 'closed':
        return 'Cerrada';
      default:
        return status;
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day/$month/$year';
  }
}