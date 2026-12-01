
import 'package:cloud_firestore/cloud_firestore.dart';

class EvidenceModel {
  final String id;
  final String inspectionId;
  final String userId;
  final String fileName;
  final String storagePath;
  final String? downloadUrl;
  final String mimeType;
  final int? fileSize;
  final DateTime capturedAt;
  final String uploadStatus;
  final DateTime? uploadedAt;
  final String? lastError;

  EvidenceModel({
    required this.id,
    required this.inspectionId,
    required this.userId,
    required this.fileName,
    required this.storagePath,
    this.downloadUrl,
    required this.mimeType,
    this.fileSize,
    required this.capturedAt,
    required this.uploadStatus,
    this.uploadedAt,
    this.lastError,
  });

  factory EvidenceModel.fromFirestore(
    Map<String, dynamic> data,
    String documentId,
  ) {
    return EvidenceModel(
      id: documentId,
      inspectionId: data['inspectionId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      fileName: data['fileName'] as String? ?? '',
      storagePath: data['storagePath'] as String? ?? '',
      downloadUrl: data['downloadUrl'] as String?,
      mimeType: data['mimeType'] as String? ?? 'image/jpeg',
      fileSize: data['fileSize'] as int?,
      capturedAt: (data['capturedAt'] as Timestamp).toDate(),
      uploadStatus: data['uploadStatus'] as String? ?? 'pending',
      uploadedAt: (data['uploadedAt'] as Timestamp?)?.toDate(),
      lastError: data['lastError'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'inspectionId': inspectionId,
      'userId': userId,
      'fileName': fileName,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
      'mimeType': mimeType,
      'fileSize': fileSize,
      'capturedAt': Timestamp.fromDate(capturedAt),
      'uploadStatus': uploadStatus,
      'uploadedAt': uploadedAt != null
          ? Timestamp.fromDate(uploadedAt!)
          : null,
      'lastError': lastError,
    };
  }


EvidenceModel copyWith({
  String? downloadUrl,
  String? uploadStatus,
  DateTime? uploadedAt,
  String? lastError,
  bool clearDownloadUrl = false,
  bool clearUploadedAt = false,
  bool clearLastError = false,
}) {
  return EvidenceModel(
    id: id,
    inspectionId: inspectionId,
    userId: userId,
    fileName: fileName,
    storagePath: storagePath,
    downloadUrl: clearDownloadUrl
        ? null
        : downloadUrl ?? this.downloadUrl,
    mimeType: mimeType,
    fileSize: fileSize,
    capturedAt: capturedAt,
    uploadStatus: uploadStatus ?? this.uploadStatus,
    uploadedAt: clearUploadedAt
        ? null
        : uploadedAt ?? this.uploadedAt,
    lastError: clearLastError
        ? null
        : lastError ?? this.lastError,
  );
}

}
