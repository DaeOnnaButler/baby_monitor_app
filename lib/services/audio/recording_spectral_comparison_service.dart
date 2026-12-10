import 'dart:io';

import '../../models/audio/frequency_analysis_config.dart';
import '../../models/audio/recording_spectral_comparison.dart';

import 'audio_integrity_service.dart';
import 'recording_frequency_analysis_service.dart';
import 'wav_inspection_service.dart';

enum SpectralComparisonStage {
  inspectingRecordings,
  analyzingOriginal,
  analyzingProcessed,
  verifyingIntegrity,
  comparingSpectra,
  completed,
}

typedef SpectralComparisonStageCallback = void Function(
  SpectralComparisonStage stage,
);

/// Performs matched frequency analysis on original
/// and processed PCM WAV recordings.
class RecordingSpectralComparisonService {
  final RecordingFrequencyAnalysisService analysisService;

  final AudioIntegrityService integrityService;

  final WavInspectionService inspectionService;

  const RecordingSpectralComparisonService({
    this.analysisService = const RecordingFrequencyAnalysisService(),
    this.integrityService = const AudioIntegrityService(),
    this.inspectionService = const WavInspectionService(),
  });

  Future<RecordingSpectralComparison> compareFiles({
    required String originalPath,
    required String processedPath,
    FrequencyAnalysisConfig? config,
    int channelIndex = 0,
    String? expectedOriginalChecksum,
    String? expectedProcessedChecksum,
    SpectralComparisonStageCallback? onStageChanged,
  }) async {
    if (originalPath.trim().isEmpty || processedPath.trim().isEmpty) {
      throw ArgumentError(
        'Recording paths cannot be empty.',
      );
    }

    if (!await File(originalPath).exists()) {
      throw FileSystemException(
        'Original recording does not exist.',
        originalPath,
      );
    }

    if (!await File(processedPath).exists()) {
      throw FileSystemException(
        'Processed recording does not exist.',
        processedPath,
      );
    }

    onStageChanged?.call(
      SpectralComparisonStage.inspectingRecordings,
    );

    final originalChecksum = await integrityService.calculateFileChecksum(
      originalPath,
    );

    final processedChecksum = await integrityService.calculateFileChecksum(
      processedPath,
    );

    if (expectedOriginalChecksum != null &&
        originalChecksum.toLowerCase() !=
            expectedOriginalChecksum.toLowerCase()) {
      throw StateError(
        'Original recording checksum mismatch.',
      );
    }

    if (expectedProcessedChecksum != null &&
        processedChecksum.toLowerCase() !=
            expectedProcessedChecksum.toLowerCase()) {
      throw StateError(
        'Processed recording checksum mismatch.',
      );
    }

    final originalInfo = await inspectionService.inspectFile(
      originalPath,
    );

    final processedInfo = await inspectionService.inspectFile(
      processedPath,
    );

    if (!originalInfo.hasAudioData || !processedInfo.hasAudioData) {
      throw StateError(
        'Both recordings must contain audio.',
      );
    }

    if (originalInfo.sampleRate != processedInfo.sampleRate ||
        originalInfo.numChannels != processedInfo.numChannels ||
        originalInfo.sampleFrameCount != processedInfo.sampleFrameCount) {
      throw StateError(
        'Recording audio properties must match.',
      );
    }

    if (channelIndex < 0 || channelIndex >= originalInfo.numChannels) {
      throw ArgumentError.value(
        channelIndex,
        'channelIndex',
        'Invalid recording channel.',
      );
    }

    final effectiveConfig = config ??
        FrequencyAnalysisConfig(
          collectTemporalFeatures: false,
        );

    onStageChanged?.call(
      SpectralComparisonStage.analyzingOriginal,
    );

    final originalAnalysis = await analysisService.analyzeFile(
      originalPath,
      config: effectiveConfig,
      channelIndex: channelIndex,
    );

    onStageChanged?.call(
      SpectralComparisonStage.analyzingProcessed,
    );

    final processedAnalysis = await analysisService.analyzeFile(
      processedPath,
      config: effectiveConfig,
      channelIndex: channelIndex,
    );

    onStageChanged?.call(
      SpectralComparisonStage.verifyingIntegrity,
    );

    if (originalAnalysis.sourceChecksum != originalChecksum) {
      throw StateError(
        'Original recording changed before analysis.',
      );
    }

    if (processedAnalysis.sourceChecksum != processedChecksum) {
      throw StateError(
        'Processed recording changed before analysis.',
      );
    }

    final finalOriginalChecksum = await integrityService.calculateFileChecksum(
      originalPath,
    );

    final finalProcessedChecksum = await integrityService.calculateFileChecksum(
      processedPath,
    );

    if (finalOriginalChecksum != originalChecksum ||
        finalProcessedChecksum != processedChecksum) {
      throw StateError(
        'Recording integrity changed during comparison.',
      );
    }

    onStageChanged?.call(
      SpectralComparisonStage.comparingSpectra,
    );

    final result = RecordingSpectralComparison(
      original: originalAnalysis,
      processed: processedAnalysis,
    );

    onStageChanged?.call(
      SpectralComparisonStage.completed,
    );

    return result;
  }
}
