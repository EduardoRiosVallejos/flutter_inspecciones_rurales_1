
import '../models/evidence_model.dart';
import '../providers/evidence_provider.dart';

class EvidenceRepository {
  final EvidenceProvider _evidenceProvider;

  EvidenceRepository({
    required EvidenceProvider evidenceProvider,
  }) : _evidenceProvider = evidenceProvider;

  // Generar ID de evidencia.
  String generateEvidenceId(String inspectionId) {
    return _evidenceProvider.generateEvidenceId(inspectionId);
  }

  // Crear evidencia.
  void createEvidence(EvidenceModel evidence) {
    _evidenceProvider.createEvidence(evidence);
  }

  // Actualizar evidencia.
  Future<void> updateEvidence(EvidenceModel evidence) async {
    await _evidenceProvider.updateEvidence(evidence);
  }

  // Obtener evidencia por ID.
  Future<EvidenceModel?> getEvidence(
    String inspectionId,
    String evidenceId,
  ) async {
    return await _evidenceProvider.getEvidence(
      inspectionId,
      evidenceId,
    );
  }

  // Obtener todas las evidencias de una inspección.
  Future<List<EvidenceModel>> getInspectionEvidences(
    String inspectionId,
  ) async {
    return await _evidenceProvider.getInspectionEvidences(
      inspectionId,
    );
  }


  // Eliminar el documento de una evidencia.
  Future<void> deleteEvidenceDocument(
    String inspectionId,
    String evidenceId,
  ) async {
    await _evidenceProvider.deleteEvidenceDocument(
      inspectionId,
      evidenceId,
    );
  }


  // Escuchar evidencias en tiempo real.
  Stream<List<EvidenceModel>> watchInspectionEvidences(
    String inspectionId,
  ) {
    return _evidenceProvider.watchInspectionEvidences(
      inspectionId,
    );
  }
}
