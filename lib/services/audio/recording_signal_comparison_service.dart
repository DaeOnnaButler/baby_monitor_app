import 'dart:async';
import 'dart:io';

import '../../core/audio/dsp/signal_comparison_accumulator.dart';

import '../../models/audio/pcm_audio_data.dart';
import '../../models/audio/recording_signal_comparison.dart';

import 'audio_integrity_service.dart';
import 'pcm_decoder_service.dart';
import 'wav_inspection_service.dart';

typedef SignalComparisonProgressCallback = void Function(
  int comparedFrames,
  int totalFrames,
);

/// Compares two PCM WAV recordings using aligned
/// samples and bounded-memory streaming.
class RecordingSignalComparisonService {
  final PcmDecoderService decoder;

  final WavInspectionService inspectionService;

  final AudioIntegrityService integrityService;

  const RecordingSignalComparisonService({
    this.decoder = const PcmDecoderService(),
    this.inspectionService = const WavInspectionService(),
    this.integrityService = const AudioIntegrityService(),
  });

  Future<RecordingSignalComparison> compareFiles({
    required String originalPath,
    required String processedPath,
    String? expectedOriginalChecksum,
    String? expectedProcessedChecksum,
    int framesPerChunk = 8192,
    SignalComparisonProgressCallback? onProgress,
  }) async {
    final startedAt = DateTime.now().toUtc();

    if (originalPath.trim().isEmpty || processedPath.trim().isEmpty) {
      throw ArgumentError(
        'Recording paths cannot be empty.',
      );
    }

    if (framesPerChunk <= 0) {
      throw ArgumentError(
        'Frames per chunk must be positive.',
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

    if (originalInfo.sampleRate != processedInfo.sampleRate) {
      throw StateError(
        'Recording sample rates do not match.',
      );
    }

    if (originalInfo.numChannels != processedInfo.numChannels) {
      throw StateError(
        'Recording channel counts do not match.',
      );
    }

    if (originalInfo.sampleFrameCount != processedInfo.sampleFrameCount) {
      throw StateError(
        'Recording frame counts do not match.',
      );
    }

    final numChannels = originalInfo.numChannels;

    final totalFrames = originalInfo.sampleFrameCount;

    final overallAccumulator = SignalComparisonAccumulator();

    final channelAccumulators = List.generate(
      numChannels,
      (_) => SignalComparisonAccumulator(),
    );

    final originalIterator = StreamIterator<PcmAudioData>(
      decoder.decodeFile(
        originalPath,
        framesPerChunk: framesPerChunk,
      ),
    );

    final processedIterator = StreamIterator<PcmAudioData>(
      decoder.decodeFile(
        processedPath,
        framesPerChunk: framesPerChunk,
      ),
    );

    var comparedFrames = 0;

    try {
      while (true) {
        final hasOriginal = await originalIterator.moveNext();

        final hasProcessed = await processedIterator.moveNext();

        if (hasOriginal != hasProcessed) {
          throw StateError(
            'Recording streams ended at '
            'different positions.',
          );
        }

        if (!hasOriginal) {
          break;
        }

        final originalChunk = originalIterator.current;

        final processedChunk = processedIterator.current;

        if (originalChunk.startFrame != comparedFrames ||
            processedChunk.startFrame != comparedFrames) {
          throw StateError(
            'Recording chunks are not aligned.',
          );
        }

        if (originalChunk.frameCount != processedChunk.frameCount) {
          throw StateError(
            'Recording chunk sizes do not match.',
          );
        }

        if (originalChunk.sampleRate != originalInfo.sampleRate ||
            processedChunk.sampleRate != originalInfo.sampleRate ||
            originalChunk.numChannels != numChannels ||
            processedChunk.numChannels != numChannels) {
          throw StateError(
            'Decoded audio properties changed.',
          );
        }

        if (comparedFrames + originalChunk.frameCount > totalFrames) {
          throw StateError(
            'Decoded frame count exceeds source metadata.',
          );
        }

        final originalSamples = originalChunk.samples;

        final processedSamples = processedChunk.samples;

        if (originalSamples.length != processedSamples.length) {
          throw StateError(
            'Decoded sample counts do not match.',
          );
        }

        for (var i = 0; i < originalSamples.length; i++) {
          final original = originalSamples[i];

          final processed = processedSamples[i];

          final channelIndex = i % numChannels;

          overallAccumulator.addSample(
            original: original,
            processed: processed,
          );

          channelAccumulators[channelIndex].addSample(
            original: original,
            processed: processed,
          );
        }

        comparedFrames += originalChunk.frameCount;

        onProgress?.call(
          comparedFrames,
          totalFrames,
        );
      }
    } finally {
      try {
        await originalIterator.cancel();
      } finally {
        await processedIterator.cancel();
      }
    }

    if (comparedFrames != totalFrames) {
      throw StateError(
        'Compared frame count does not match '
        'recording metadata.',
      );
    }

    final finalOriginalChecksum = await integrityService.calculateFileChecksum(
      originalPath,
    );

    final finalProcessedChecksum = await integrityService.calculateFileChecksum(
      processedPath,
    );

    if (finalOriginalChecksum != originalChecksum) {
      throw StateError(
        'Original recording changed during comparison.',
      );
    }

    if (finalProcessedChecksum != processedChecksum) {
      throw StateError(
        'Processed recording changed during comparison.',
      );
    }

    return RecordingSignalComparison(
      originalFileInfo: originalInfo,
      processedFileInfo: processedInfo,
      originalChecksum: originalChecksum,
      processedChecksum: processedChecksum,
      overallMetrics: overallAccumulator.build(),
      channelMetrics: channelAccumulators
          .map((accumulator) => accumulator.build())
          .toList(),
      comparisonStartedAt: startedAt,
      comparisonCompletedAt: DateTime.now().toUtc(),
    );
  }
}
