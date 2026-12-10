import '../../models/audio/audio_processing_comparison.dart';
import '../../models/audio/frequency_analysis_config.dart';
import '../../models/audio/processed_audio_result.dart';
import '../../models/audio/recording_spectral_comparison.dart';

import 'audio_integrity_service.dart';
import 'recording_signal_comparison_service.dart';
import 'recording_spectral_comparison_service.dart';

enum AudioProcessingComparisonStage {
  validatingConfiguration,
  comparingSignals,
  comparingSpectra,
  verifyingIntegrity,
  buildingResult,
  completed,
}

typedef AudioProcessingComparisonStageCallback = void Function(
  AudioProcessingComparisonStage stage,
);

typedef SpectralChannelProgressCallback = void Function(
  int completedChannels,
  int totalChannels,
);

/// Coordinates the complete comparison of
/// an original and processed audio recording.
class AudioProcessingComparisonService {
  final RecordingSignalComparisonService signalComparisonService;

  final RecordingSpectralComparisonService spectralComparisonService;

  final AudioIntegrityService integrityService;

  const AudioProcessingComparisonService({
    this.signalComparisonService = const RecordingSignalComparisonService(),
    this.spectralComparisonService = const RecordingSpectralComparisonService(),
    this.integrityService = const AudioIntegrityService(),
  });

  Future<AudioProcessingComparison> compare({
    required ProcessedAudioResult processingResult,
    bool includeSpectralComparison = true,
    List<int>? spectralChannelIndices,
    FrequencyAnalysisConfig? frequencyConfig,
    int framesPerChunk = 8192,
    AudioProcessingComparisonStageCallback? onStageChanged,
    SignalComparisonProgressCallback? onSignalProgress,
    SpectralChannelProgressCallback? onSpectralProgress,
  }) async {
    final startedAt = DateTime.now().toUtc();

    onStageChanged?.call(
      AudioProcessingComparisonStage.validatingConfiguration,
    );

    if (framesPerChunk <= 0) {
      throw ArgumentError.value(
        framesPerChunk,
        'framesPerChunk',
        'Frames per chunk must be positive.',
      );
    }

    if (!includeSpectralComparison && spectralChannelIndices != null) {
      throw ArgumentError(
        'Spectral channels cannot be selected '
        'when spectral comparison is disabled.',
      );
    }

    final channels = <int>[];

    if (includeSpectralComparison) {
      channels.addAll(
        spectralChannelIndices ??
            List.generate(
              processingResult.numChannels,
              (index) => index,
            ),
      );

      final uniqueChannels = <int>{};

      for (final channel in channels) {
        if (channel < 0 || channel >= processingResult.numChannels) {
          throw ArgumentError.value(
            channel,
            'spectralChannelIndices',
            'Invalid audio channel.',
          );
        }

        if (!uniqueChannels.add(channel)) {
          throw ArgumentError(
            'Duplicate spectral channel: $channel',
          );
        }
      }

      channels.sort();
    }

    final originalPath = processingResult.sourcePath;

    final processedPath = processingResult.outputPath;

    onStageChanged?.call(
      AudioProcessingComparisonStage.comparingSignals,
    );

    final signalComparison = await signalComparisonService.compareFiles(
      originalPath: originalPath,
      processedPath: processedPath,
      expectedOriginalChecksum: processingResult.sourceChecksum,
      expectedProcessedChecksum: processingResult.outputChecksum,
      framesPerChunk: framesPerChunk,
      onProgress: onSignalProgress,
    );

    final spectralComparisons = <RecordingSpectralComparison>[];

    if (channels.isNotEmpty) {
      onStageChanged?.call(
        AudioProcessingComparisonStage.comparingSpectra,
      );

      onSpectralProgress?.call(
        0,
        channels.length,
      );

      final effectiveFrequencyConfig = frequencyConfig ??
          FrequencyAnalysisConfig(
            collectTemporalFeatures: false,
          );

      for (final channel in channels) {
        final comparison = await spectralComparisonService.compareFiles(
          originalPath: originalPath,
          processedPath: processedPath,
          config: effectiveFrequencyConfig,
          channelIndex: channel,
          expectedOriginalChecksum: processingResult.sourceChecksum,
          expectedProcessedChecksum: processingResult.outputChecksum,
        );

        spectralComparisons.add(comparison);

        onSpectralProgress?.call(
          spectralComparisons.length,
          channels.length,
        );
      }
    }

    onStageChanged?.call(
      AudioProcessingComparisonStage.verifyingIntegrity,
    );

    final finalOriginalChecksum = await integrityService.calculateFileChecksum(
      originalPath,
    );

    final finalProcessedChecksum = await integrityService.calculateFileChecksum(
      processedPath,
    );

    if (finalOriginalChecksum.toLowerCase() !=
        processingResult.sourceChecksum.toLowerCase()) {
      throw StateError(
        'Original recording changed during '
        'consolidated comparison.',
      );
    }

    if (finalProcessedChecksum.toLowerCase() !=
        processingResult.outputChecksum.toLowerCase()) {
      throw StateError(
        'Processed recording changed during '
        'consolidated comparison.',
      );
    }

    onStageChanged?.call(
      AudioProcessingComparisonStage.buildingResult,
    );

    final result = AudioProcessingComparison(
      processingResult: processingResult,
      signalComparison: signalComparison,
      spectralComparisons: spectralComparisons,
      comparisonStartedAt: startedAt,
      comparisonCompletedAt: DateTime.now().toUtc(),
    );

    onStageChanged?.call(
      AudioProcessingComparisonStage.completed,
    );

    return result;
  }
}
