import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/evidence_model.dart';

class EvidenceProvider {
  final FirebaseFirestore _firestore;

  EvidenceProvider({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Obtener la subcolección de evidencias de una inspección.
  CollectionReference<Map<String, dynamic>> _evidencesCollection(
    String inspectionId,
  ) {
    return _firestore
        .collection('inspections')
        .doc(inspectionId)
        .collection('evidences');
  }

  // Generar un ID único para una evidencia.
  String generateEvidenceId(String inspectionId) {
    return _evidencesCollection(inspectionId).doc().id;
  }

  // Crear una evidencia en Firestore.
  void createEvidence(EvidenceModel evidence) {
    debugPrint('EVIDENCIA ENVIADA A FIRESTORE: ${evidence.id}');

    final writeFuture = _evidencesCollection(evidence.inspectionId)
        .doc(evidence.id)
        .set(evidence.toFirestore());

    unawaited(
      writeFuture.then((_) {
        debugPrint('EVIDENCIA GUARDADA: ${evidence.id}');
      }).catchError((Object error) {
        debugPrint(
          'ERROR AL GUARDAR EVIDENCIA ${evidence.id}: $error',
        );
      }),
    );
  }

  Future<void> updateEvidence(EvidenceModel evidence) async {
    debugPrint('ACTUALIZACIÓN DE EVIDENCIA: ${evidence.id}');

    try {
      await _evidencesCollection(evidence.inspectionId)
          .doc(evidence.id)
          .update(evidence.toFirestore());

      debugPrint('EVIDENCIA ACTUALIZADA: ${evidence.id}');
    } catch (error) {
      debugPrint(
        'ERROR AL ACTUALIZAR EVIDENCIA ${evidence.id}: $error',
      );
      rethrow;
    }
  }

  // Eliminar el documento de una evidencia en Firestore.
  Future<void> deleteEvidenceDocument(
    String inspectionId,
    String evidenceId,
  ) async {
    debugPrint('ELIMINACIÓN DE EVIDENCIA: $evidenceId');

    try {
      await _evidencesCollection(inspectionId)
          .doc(evidenceId)
          .delete();

      debugPrint(
        'DOCUMENTO DE EVIDENCIA ELIMINADO: $evidenceId',
      );
    } catch (error) {
      debugPrint(
        'ERROR AL ELIMINAR DOCUMENTO DE EVIDENCIA '
        '$evidenceId: $error',
      );
      rethrow;
    }
  }

  // Obtener una evidencia por su ID.
  Future<EvidenceModel?> getEvidence(
    String inspectionId,
    String evidenceId,
  ) async {
    final document = await _evidencesCollection(inspectionId)
        .doc(evidenceId)
        .get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return EvidenceModel.fromFirestore(
      document.data()!,
      document.id,
    );
  }

  // Obtener todas las evidencias de una inspección.
  Future<List<EvidenceModel>> getInspectionEvidences(
    String inspectionId,
  ) async {
    final query = await _evidencesCollection(inspectionId).get();

    return query.docs
        .map(
          (document) => EvidenceModel.fromFirestore(
            document.data(),
            document.id,
          ),
        )
        .toList();
  }

  // Escuchar evidencias de una inspección en tiempo real.
  Stream<List<EvidenceModel>> watchInspectionEvidences(
    String inspectionId,
  ) {
    return _evidencesCollection(inspectionId)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => EvidenceModel.fromFirestore(
                  document.data(),
                  document.id,
                ),
              )
              .toList(),
        );
  }
}