import 'audio_metadata.dart';
import 'audio_inspection_status.dart';

/// An application-owned temporary copy of imported audio.
class ImportedAudio {
  final String localPath;
  final String originalFileName;
  final AudioMetadata metadata;

  const ImportedAudio({
    required this.localPath,
    required this.originalFileName,
    required this.metadata,
  });

  DateTime? get importedAt => metadata.importedAt;

  Duration? get measuredDuration =>
      metadata.hasSuccessfulInspection ? metadata.duration : null;

  int? get fileSizeBytes => metadata.fileSizeBytes;

  String? get checksum => metadata.sha256Checksum;

  bool get hasMeasuredDuration => measuredDuration != null;

  bool get hasVerifiedIntegrity => metadata.hasIntegrityChecksum;

  bool get hasTechnicalMetadata => metadata.hasSuccessfulInspection;

  bool get requiresReview =>
      metadata.inspectionStatus == AudioInspectionStatus.invalidAudio ||
      metadata.hasInspectionLimitation;
}
