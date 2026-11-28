
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/inspection_form_controller.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class InspectionFormView extends GetView<InspectionFormController> {
  const InspectionFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva inspección'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Registrar inspección',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Completa los siguientes datos para registrar una nueva inspección.',
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 25),

              _buildTextField(
                controller: controller.titleController,
                label: 'Título',
                hint: 'Ej. Inspección de camino rural',
                icon: Icons.title,
              ),

              const SizedBox(height: 18),

              _buildTextField(
                controller: controller.typeController,
                label: 'Tipo de inspección',
                hint: 'Ej. Camino, infraestructura, terreno',
                icon: Icons.category,
              ),

              const SizedBox(height: 18),

              _buildTextField(
                controller: controller.descriptionController,
                label: 'Descripción',
                hint: 'Describe el motivo de la inspección',
                icon: Icons.description,
                maxLines: 4,
              ),

              const SizedBox(height: 18),

              _buildTextField(
                controller: controller.observationsController,
                label: 'Observaciones (opcional)',
                hint: 'Agrega observaciones adicionales',
                icon: Icons.notes,
                maxLines: 3,
                required: false,
              ),

              Obx(
                () => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.location_on, color: Colors.blue),
                          SizedBox(width: 8),
                          Text(
                            'Ubicación GPS',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      if (controller.latitude.value != null &&
                          controller.longitude.value != null) ...[
                        const Text(
                          'Ubicación capturada correctamente.',
                          style: TextStyle(color: Colors.green),
                        ),
                        const SizedBox(height: 8),
                        Text('Latitud: ${controller.latitude.value}'),
                        Text('Longitud: ${controller.longitude.value}'),
                      ] else
                        const Text(
                          'Todavía no se ha capturado la ubicación.',
                          style: TextStyle(color: Colors.grey),
                        ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: controller.isGettingLocation.value
                              ? null
                              : controller.captureLocation,
                          icon: controller.isGettingLocation.value
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                          label: Text(
                            controller.isGettingLocation.value
                                ? 'Obteniendo ubicación...'
                                : 'Obtener ubicación',
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: controller.openLocationSettings,
                          icon: const Icon(Icons.settings),
                          label: const Text('Abrir ajustes de ubicación'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

Obx(
  () => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey.shade300),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.camera_alt, color: Colors.blue),
            SizedBox(width: 8),
            Text(
              'Fotografías y evidencias',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        Text(
          '${controller.selectedImages.length} de '
          '${InspectionFormController.maxEvidenceImages} fotografías seleccionadas',
          style: const TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: controller.isPickingImage.value ||
                        controller.selectedImages.length >=
                            InspectionFormController.maxEvidenceImages
                    ? null
                    : () => controller.addEvidence(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Cámara'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.isPickingImage.value ||
                        controller.selectedImages.length >=
                            InspectionFormController.maxEvidenceImages
                    ? null
                    : () => controller.addEvidence(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galería'),
              ),
            ),
          ],
        ),

        if (controller.isPickingImage.value) ...[
          const SizedBox(height: 12),
          const Center(
            child: CircularProgressIndicator(),
          ),
        ],

        if (controller.selectedImages.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(
              controller.selectedImages.length,
              (index) {
                final image = controller.selectedImages[index];

                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(image.path),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => controller.removeEvidence(index),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    ),
  ),
),

const SizedBox(height: 30),


              Obx(
                () => SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                  onPressed: controller.isLoading.value
                      ? null
                      : () async {
                          debugPrint('BOTON: presionado');

                          final saved = await controller.saveInspection();

                          debugPrint('RESULTADO DEL GUARDADO: $saved');

                          if (saved) {
                            debugPrint('NAVEGACION: regresando a Home');

                            Get.back();

                            Get.snackbar(
                              'Inspección registrada',
                              'La inspección se registró correctamente.',
                              duration: const Duration(seconds: 4),
                            );
                          } else {
                            debugPrint(
                              'NAVEGACION: no se ejecuto porque saved es false',
                            );
                          }
                        },
                    icon: controller.isLoading.value
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      controller.isLoading.value
                          ? 'Guardando...'
                          : 'Guardar inspección',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty)) {
          return 'Este campo es obligatorio.';
        }

        return null;
      },
    );
  }
}
