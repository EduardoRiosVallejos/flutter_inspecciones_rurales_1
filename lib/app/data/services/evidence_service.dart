
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class EvidenceService {
  final ImagePicker _imagePicker;

  EvidenceService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  // Seleccionar o tomar una fotografía.
  Future<XFile?> pickImage({
    required ImageSource source,
  }) async {
    return await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
    );
  }

  // Obtener el directorio persistente de una evidencia.
  Future<Directory> _getEvidenceDirectory({
    required String userId,
    required String inspectionId,
  }) async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final evidenceDirectory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}'
      'evidences${Platform.pathSeparator}'
      '$userId${Platform.pathSeparator}'
      '$inspectionId',
    );

    if (!await evidenceDirectory.exists()) {
      await evidenceDirectory.create(recursive: true);
    }

    return evidenceDirectory;
  }

  // Copiar la fotografía al almacenamiento persistente.
  Future<File> saveImage({
    required XFile image,
    required String userId,
    required String inspectionId,
    required String evidenceId,
  }) async {
    final directory = await _getEvidenceDirectory(
      userId: userId,
      inspectionId: inspectionId,
    );

    final extension = image.path.contains('.')
        ? image.path.split('.').last.toLowerCase()
        : 'jpg';

    final fileName = '$evidenceId.$extension';

    final destination = File(
      '${directory.path}${Platform.pathSeparator}$fileName',
    );

    return await File(image.path).copy(destination.path);
  }

  // Reconstruir la ubicación local de una fotografía.
  Future<File> getLocalImage({
    required String userId,
    required String inspectionId,
    required String fileName,
  }) async {
    final directory = await _getEvidenceDirectory(
      userId: userId,
      inspectionId: inspectionId,
    );

    return File(
      '${directory.path}${Platform.pathSeparator}$fileName',
    );
  }

  // Comprobar si el archivo todavía existe.
  Future<bool> imageExists({
    required String userId,
    required String inspectionId,
    required String fileName,
  }) async {
    final file = await getLocalImage(
      userId: userId,
      inspectionId: inspectionId,
      fileName: fileName,
    );

    return await file.exists();
  }

  // Eliminar las fotografías locales de una inspección.
  Future<void> deleteLocalEvidenceDirectory({
    required String userId,
    required String inspectionId,
  }) async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final evidenceDirectory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}'
      'evidences${Platform.pathSeparator}'
      '$userId${Platform.pathSeparator}'
      '$inspectionId',
    );

    if (await evidenceDirectory.exists()) {
      await evidenceDirectory.delete(recursive: true);
    }
  }
}
