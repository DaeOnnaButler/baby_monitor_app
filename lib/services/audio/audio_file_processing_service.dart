import 'dart:io';
import 'dart:math' as math;

import '../../core/audio/dsp/cascaded_biquad_filter.dart';

import '../../models/audio/audio_filter_provenance.dart';
import '../../models/audio/audio_filter_statistics.dart';
import '../../models/audio/filter_pipeline_config.dart';
import '../../models/audio/processed_audio_result.dart';
import '../../models/audio/wav_output_config.dart';

import 'audio_integrity_service.dart';
import 'pcm_wav_writer.dart';
import 'streaming_audio_filter_service.dart';
import 'wav_inspection_service.dart';

enum AudioFileProcessingStage {
  inspectingSource,
  verifyingSource,
  preparingPipeline,
  filteringAudio,
  finalizingOutput,
  verifyingOutput,
  completed,
}

typedef AudioFileProcessingStageCallback = void Function(
  AudioFileProcessingStage stage,
);

/// Coordinates a complete audio filtering experiment.
///
/// The original recording is opened only for reading.
/// Processed audio is written to a separate WAV file.
class AudioFileProcessingService {
  final WavInspectionService inspectionService;

  final AudioIntegrityService integrityService;

  final StreamingAudioFilterService streamingService;

  const AudioFileProcessingService({
    this.inspectionService = const WavInspectionService(),
    this.integrityService = const AudioIntegrityService(),
    this.streamingService = const StreamingAudioFilterService(),
  });

  static String _generateProcessingId() {
    final random = math.Random.secure();

    final identifier = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();

    return 'processing_$identifier';
  }

  /// Processes a complete PCM WAV recording.
  ///
  /// Existing output files are rejected.
  /// No automatic normalization is applied.
  Future<ProcessedAudioResult> processFile({
    required String sourcePath,
    required String outputPath,
    required FilterPipelineConfig pipelineConfig,
    WavOutputConfig? outputConfig,
    String? sourceRecordingId,
    String? expectedSourceChecksum,
    int framesPerChunk = 8192,
    AudioFileProcessingStageCallback? onStageChanged,
    AudioFilterProgressCallback? onProgress,
  }) async {
    final startedAt = DateTime.now().toUtc();

    final effectiveOutputConfig = outputConfig ?? WavOutputConfig();

    if (sourcePath.trim().isEmpty || outputPath.trim().isEmpty) {
      throw ArgumentError(
        'Source and output paths cannot be empty.',
      );
    }

    if (framesPerChunk <= 0) {
      throw ArgumentError.value(
        framesPerChunk,
        'framesPerChunk',
        'Frames per chunk must be positive.',
      );
    }

    if (sourceRecordingId != null && sourceRecordingId.trim().isEmpty) {
      throw ArgumentError(
        'Source recording ID cannot be empty.',
      );
    }

    final sourceFile = File(sourcePath).absolute;
    final outputFile = File(outputPath).absolute;

    if (!await sourceFile.exists()) {
      throw FileSystemException(
        'Source audio file does not exist.',
        sourceFile.path,
      );
    }

    final canonicalSourcePath = await sourceFile.resolveSymbolicLinks();

    if (!await outputFile.parent.exists()) {
      throw FileSystemException(
        'Output directory does not exist.',
        outputFile.parent.path,
      );
    }

    final canonicalOutputParent =
        await outputFile.parent.resolveSymbolicLinks();

    final outputFileName = outputFile.uri.pathSegments.last;

    final canonicalOutputPath = '$canonicalOutputParent'
        '${Platform.pathSeparator}'
        '$outputFileName';

    if (canonicalSourcePath == canonicalOutputPath) {
      throw ArgumentError(
        'Source and output must be different files.',
      );
    }

    if (await FileSystemEntity.type(
          canonicalOutputPath,
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound) {
      throw FileSystemException(
        'Output file already exists.',
        canonicalOutputPath,
      );
    }

    PcmWavWriter? writer;

    var outputPublished = false;

    AudioFilterStatistics? statistics;

    try {
      onStageChanged?.call(
        AudioFileProcessingStage.inspectingSource,
      );

      final sourceInfo = await inspectionService.inspectFile(
        canonicalSourcePath,
      );

      if (!sourceInfo.hasAudioData) {
        throw StateError(
          'The source recording contains no audio.',
        );
      }

      onStageChanged?.call(
        AudioFileProcessingStage.verifyingSource,
      );

      final sourceChecksum = await integrityService.calculateFileChecksum(
        canonicalSourcePath,
      );

      if (expectedSourceChecksum != null &&
          sourceChecksum.toLowerCase() !=
              expectedSourceChecksum.toLowerCase()) {
        throw StateError(
          'Source recording checksum does not '
          'match the expected checksum.',
        );
      }

      onStageChanged?.call(
        AudioFileProcessingStage.preparingPipeline,
      );

      pipelineConfig.validateForSampleRate(
        sourceInfo.sampleRate,
      );

      final cascade = CascadedBiquadFilter.fromConfig(
        config: pipelineConfig,
        sampleRate: sourceInfo.sampleRate,
      );

      if (!cascade.isStable) {
        throw StateError(
          'The requested filter pipeline is unstable.',
        );
      }

      final expectedOutputSize = effectiveOutputConfig.estimateFileSize(
        frameCount: sourceInfo.sampleFrameCount,
        numChannels: sourceInfo.numChannels,
      );

      if (expectedOutputSize - 8 > PcmWavWriter.maximumUint32) {
        throw StateError(
          'The processed recording would exceed '
          'the standard RIFF WAV size limit.',
        );
      }

      final activeWriter = await PcmWavWriter.open(
        outputPath: canonicalOutputPath,
        sampleRate: sourceInfo.sampleRate,
        numChannels: sourceInfo.numChannels,
        config: effectiveOutputConfig,
      );

      writer = activeWriter;

      onStageChanged?.call(
        AudioFileProcessingStage.filteringAudio,
      );

      final filteredChunks = streamingService.filterFile(
        canonicalSourcePath,
        config: pipelineConfig,
        framesPerChunk: framesPerChunk,
        onProgress: onProgress,
        onCompleted: (result) {
          statistics = result;
        },
      );

      await for (final chunk in filteredChunks) {
        await activeWriter.writeChunk(chunk);
      }

      final completedStatistics = statistics;

      if (completedStatistics == null) {
        throw StateError(
          'Audio filtering did not produce '
          'completed signal statistics.',
        );
      }

      if (activeWriter.writtenFrames != sourceInfo.sampleFrameCount) {
        throw StateError(
          'Processed frame count does not '
          'match the original recording.',
        );
      }

      onStageChanged?.call(
        AudioFileProcessingStage.finalizingOutput,
      );

      final finalSourceChecksum = await integrityService.calculateFileChecksum(
        canonicalSourcePath,
      );

      if (finalSourceChecksum != sourceChecksum) {
        throw StateError(
          'The original recording changed '
          'during processing.',
        );
      }

      final finalizedFile = await activeWriter.finalize(
        expectedFrameCount: sourceInfo.sampleFrameCount,
      );

      outputPublished = true;

      onStageChanged?.call(
        AudioFileProcessingStage.verifyingOutput,
      );

      final outputInfo = await inspectionService.inspectFile(
        finalizedFile.path,
      );

      if (outputInfo.sampleRate != sourceInfo.sampleRate) {
        throw StateError(
          'Output sample rate does not match source.',
        );
      }

      if (outputInfo.numChannels != sourceInfo.numChannels) {
        throw StateError(
          'Output channel count does not match source.',
        );
      }

      if (outputInfo.sampleFrameCount != sourceInfo.sampleFrameCount) {
        throw StateError(
          'Output frame count does not match source.',
        );
      }

      if (outputInfo.bitsPerSample != effectiveOutputConfig.bitsPerSample) {
        throw StateError(
          'Output bit depth does not match '
          'the requested configuration.',
        );
      }

      if (outputInfo.fileSizeBytes != expectedOutputSize) {
        throw StateError(
          'Output file size does not match '
          'the expected WAV size.',
        );
      }

      final outputChecksum = await integrityService.calculateFileChecksum(
        finalizedFile.path,
      );

      final verifiedSourceChecksum =
          await integrityService.calculateFileChecksum(
        canonicalSourcePath,
      );

      if (verifiedSourceChecksum != sourceChecksum) {
        throw StateError(
          'The original recording changed '
          'during output verification.',
        );
      }

      final completedAt = DateTime.now().toUtc();

      final provenance = AudioFilterProvenance(
        pipelineConfig: pipelineConfig,
        outputConfig: effectiveOutputConfig,
        sampleRate: sourceInfo.sampleRate,
        numChannels: sourceInfo.numChannels,
        framesPerChunk: framesPerChunk,
        coefficients: cascade.coefficients,
        processingStartedAt: startedAt,
        processingCompletedAt: completedAt,
      );

      final result = ProcessedAudioResult(
        processingId: _generateProcessingId(),
        sourceRecordingId: sourceRecordingId,
        sourcePath: canonicalSourcePath,
        outputPath: finalizedFile.path,
        sourceChecksum: sourceChecksum,
        outputChecksum: outputChecksum,
        sourceFileInfo: sourceInfo,
        outputFileInfo: outputInfo,
        provenance: provenance,
        statistics: completedStatistics,
        clippedSampleCount: activeWriter.clippedSampleCount,
        saturatedSampleCount: activeWriter.saturatedSampleCount,
      );

      onStageChanged?.call(
        AudioFileProcessingStage.completed,
      );

      return result;
    } catch (_) {
      if (writer != null) {
        try {
          await writer.abort();
        } catch (_) {
          // Cleanup is best effort.
        }
      }

      if (outputPublished) {
        try {
          final failedOutput = File(canonicalOutputPath);

          if (await failedOutput.exists()) {
            await failedOutput.delete();
          }
        } catch (_) {
          // Cleanup is best effort.
        }
      }

      rethrow;
    }
  }
}
