
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/inspection_detail_controller.dart';

class InspectionDetailView
    extends GetView<InspectionDetailController> {
  const InspectionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de inspección'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Eliminar inspección',
            onPressed: () {
              Get.dialog(
                AlertDialog(
                  title: const Text('Eliminar inspección'),
                  content: const Text(
                    '¿Estás seguro de que deseas eliminar esta inspección? '
                    'Esta acción no se puede deshacer.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Get.back();
                      },
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () {
                        Get.back();
                        controller.deleteInspection();
                      },
                      child: const Text(
                        'Eliminar',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),

      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (controller.errorMessage.value.isNotEmpty) {
          return Center(
            child: Text(controller.errorMessage.value),
          );
        }

        final inspection = controller.inspection.value;

        if (inspection == null) {
          return const Center(
            child: Text('No se encontró la inspección.'),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                inspection.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              _buildInfo('Tipo', inspection.type),

              _buildInfo(
                'Descripción',
                inspection.description,
              ),

              _buildInfo(
                'Observaciones',
                inspection.observations,
              ),

              _buildInfo(
                'Estado',
                inspection.status,
              ),

              _buildInfo(
                'Fecha de creación',
                _formatDate(inspection.createdAt),
              ),

              _buildInfo(
                'Última actualización',
                _formatDate(inspection.updatedAt),
              ),

              if (inspection.latitude != null)
                _buildInfo(
                  'Latitud',
                  inspection.latitude.toString(),
                ),

              if (inspection.longitude != null)
                _buildInfo(
                  'Longitud',
                  inspection.longitude.toString(),
                ),

              const SizedBox(height: 10),

              const Divider(),

              const SizedBox(height: 15),

              const Text(
                'Fotografías y evidencias',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              _buildEvidenceSection(),
            ],
          ),
        );
      }),

      floatingActionButton: Obx(() {
        final inspection = controller.inspection.value;

        if (inspection == null ||
            controller.isLoading.value) {
          return const SizedBox.shrink();
        }

        return FloatingActionButton.extended(
          onPressed: () async {
            final updated = await Get.toNamed(
              AppRoutes.inspectionEdit,
              arguments: inspection,
            );

            if (updated == true) {
              await controller.loadInspection();
            }
          },
          icon: const Icon(Icons.edit),
          label: const Text('Editar'),
        );
      }),
    );
  }

  // Mostrar las fotografías recuperadas del dispositivo.
  Widget _buildEvidenceSection() {
    return Obx(() {
      if (controller.isLoadingEvidences.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        );
      }

      if (controller.evidenceErrorMessage.value.isNotEmpty) {
        return Text(
          controller.evidenceErrorMessage.value,
          style: const TextStyle(color: Colors.red),
        );
      }

      if (controller.evidenceImages.isEmpty) {
        return const Text(
          'Esta inspección no tiene fotografías disponibles.',
          style: TextStyle(fontSize: 15),
        );
      }

      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: controller.evidenceImages.length,
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (context, index) {
          final File image = controller.evidenceImages[index];

          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              image,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 40,
                      color: Colors.grey,
                    ),
                  ),
                );
              },
            ),
          );
        },
      );
    });
  }

  Widget _buildInfo(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            value.isEmpty ? 'Sin información' : value,
            style: const TextStyle(fontSize: 16),
          ),

          const Divider(),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
