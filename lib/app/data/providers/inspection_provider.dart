import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/inspection_model.dart';

class InspectionProvider {
  final FirebaseFirestore _firestore;

  InspectionProvider({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>
      get _inspectionsCollection =>
          _firestore.collection('inspections');

  // Esperar a que Firestore confirme las escrituras pendientes.
  Future<void> waitForPendingWrites() async {
    await _firestore.waitForPendingWrites();
  }

  // Generar ID antes de guardar la inspección.
  String generateInspectionId() {
    return _inspectionsCollection.doc().id;
  }

  // Crear inspección sin esperar la confirmación del servidor.
  void createInspection(InspectionModel inspection) {
    debugPrint(
      'INSPECCIÓN ENVIADA A FIRESTORE: ${inspection.id}',
    );

    final writeFuture = _inspectionsCollection
        .doc(inspection.id)
        .set(inspection.toFirestore());

    unawaited(
      writeFuture.then((_) {
        debugPrint(
          'INSPECCIÓN SINCRONIZADA CON FIRESTORE: ${inspection.id}',
        );
      }).catchError((Object error) {
        debugPrint(
          'ERROR AL SINCRONIZAR INSPECCIÓN ${inspection.id}: $error',
        );
      }),
    );
  }

  // Actualizar una inspección existente.
  void updateInspection(InspectionModel inspection) {
    debugPrint('ACTUALIZACIÓN ENVIADA: ${inspection.id}');

    final updateFuture = _inspectionsCollection
        .doc(inspection.id)
        .update(inspection.toFirestore());

    unawaited(
      updateFuture.then((_) {
        debugPrint(
          'INSPECCIÓN ACTUALIZADA EN FIRESTORE: ${inspection.id}',
        );
      }).catchError((Object error) {
        debugPrint(
          'ERROR AL ACTUALIZAR ${inspection.id}: $error',
        );
      }),
    );
  }

  // Eliminar definitivamente una inspección de Firestore.
  // Este método espera la confirmación de la operación.
  Future<void> deleteInspection(String inspectionId) async {
    debugPrint('ELIMINACIÓN FINAL SOLICITADA: $inspectionId');

    try {
      await _inspectionsCollection.doc(inspectionId).delete();

      debugPrint(
        'INSPECCIÓN ELIMINADA DE FIRESTORE: $inspectionId',
      );
    } catch (error) {
      debugPrint(
        'ERROR AL ELIMINAR INSPECCIÓN $inspectionId: $error',
      );
      rethrow;
    }
  }

  // Marcar una inspección para eliminarla posteriormente.
  Future<void> markInspectionPendingDelete(
    String inspectionId,
  ) async {
    debugPrint('ELIMINACIÓN PENDIENTE: $inspectionId');

    try {
      await _inspectionsCollection.doc(inspectionId).update({
        'isPendingDelete': true,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });

      debugPrint(
        'MARCA DE ELIMINACIÓN SINCRONIZADA: $inspectionId',
      );
    } catch (error) {
      debugPrint(
        'ERROR AL MARCAR ELIMINACIÓN $inspectionId: $error',
      );
      rethrow;
    }
  }

  // Obtener una inspección por su ID.
  Future<InspectionModel?> getInspection(String id) async {
    final document =
        await _inspectionsCollection.doc(id).get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    return InspectionModel.fromFirestore(
      document.data()!,
      document.id,
    );
  }

  // Obtener las inspecciones de un usuario una sola vez.
  Future<List<InspectionModel>> getUserInspections(
    String userId,
  ) async {
    final query = await _inspectionsCollection
        .where('userId', isEqualTo: userId)
        .get();

    return query.docs
        .map(
          (document) => InspectionModel.fromFirestore(
            document.data(),
            document.id,
          ),
        )
        .toList();
  }

  // Escuchar las inspecciones del usuario en tiempo real.
  Stream<List<InspectionModel>> watchUserInspections(
    String userId,
  ) {
    return _inspectionsCollection
        .where('userId', isEqualTo: userId)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => snapshot.docs
              .map(
                (document) => InspectionModel.fromFirestore(
                  document.data(),
                  document.id,
                ),
              )
              .toList(),
        );
  }
  Stream<QuerySnapshot<Map<String, dynamic>>>
      watchUserInspectionsWithMetadata(String userId) {
    return _inspectionsCollection
        .where('userId', isEqualTo: userId)
        .snapshots(includeMetadataChanges: true);
  }
}