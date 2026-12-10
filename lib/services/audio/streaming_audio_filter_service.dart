import 'dart:typed_data';

import '../../core/audio/dsp/cascaded_biquad_filter.dart';

import '../../models/audio/audio_filter_statistics.dart';
import '../../models/audio/filtered_audio_chunk.dart';
import '../../models/audio/filter_pipeline_config.dart';
import '../../models/audio/pcm_audio_data.dart';

import 'pcm_decoder_service.dart';
import 'wav_inspection_service.dart';

typedef AudioFilterProgressCallback = void Function(
  int processedFrames,
  int totalFrames,
);

typedef AudioFilterStatisticsCallback = void Function(
  AudioFilterStatistics statistics,
);

/// Filters PCM audio using bounded-size blocks.
///
/// Each channel receives an independent filter
/// cascade, preserving channel separation and
/// continuity between consecutive audio blocks.
///
/// This service does not modify or write files.
class StreamingAudioFilterService {
  final PcmDecoderService decoder;

  final WavInspectionService inspectionService;

  const StreamingAudioFilterService({
    this.decoder = const PcmDecoderService(),
    this.inspectionService = const WavInspectionService(),
  });

  /// Filters an existing stream of decoded PCM
  /// audio blocks.
  Stream<FilteredAudioChunk> filterChunks(
    Stream<PcmAudioData> chunks, {
    required FilterPipelineConfig config,
    required int sampleRate,
    required int numChannels,
    int startFrame = 0,
    int? expectedFrameCount,
    AudioFilterProgressCallback? onProgress,
    AudioFilterStatisticsCallback? onCompleted,
  }) async* {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    if (numChannels <= 0) {
      throw ArgumentError.value(
        numChannels,
        'numChannels',
      );
    }

    if (startFrame < 0) {
      throw ArgumentError.value(
        startFrame,
        'startFrame',
      );
    }

    if (expectedFrameCount != null && expectedFrameCount < 0) {
      throw ArgumentError.value(
        expectedFrameCount,
        'expectedFrameCount',
      );
    }

    config.validateForSampleRate(sampleRate);

    final prototype = CascadedBiquadFilter.fromConfig(
      config: config,
      sampleRate: sampleRate,
    );

    // Every channel has independent state.
    final channelFilters = List.generate(
      numChannels,
      (_) => prototype.freshInstance(),
      growable: false,
    );

    final statistics = AudioFilterStatisticsAccumulator();

    var nextExpectedFrame = startFrame;
    var processedFrames = 0;

    if (expectedFrameCount != null) {
      onProgress?.call(
        0,
        expectedFrameCount,
      );
    }

    await for (final chunk in chunks) {
      if (chunk.sampleRate != sampleRate) {
        throw StateError(
          'Audio sample rate changed during '
          'streaming processing.',
        );
      }

      if (chunk.numChannels != numChannels) {
        throw StateError(
          'Audio channel count changed during '
          'streaming processing.',
        );
      }

      if (chunk.startFrame != nextExpectedFrame) {
        throw StateError(
          'Noncontiguous audio frames. '
          'Expected $nextExpectedFrame, '
          'received ${chunk.startFrame}.',
        );
      }

      if (chunk.isEmpty) {
        continue;
      }

      if (expectedFrameCount != null &&
          processedFrames + chunk.frameCount > expectedFrameCount) {
        throw StateError(
          'Audio stream contains more frames '
          'than expected.',
        );
      }

      final input = chunk.samples;

      final output = Float64List(
        input.length,
      );

      for (var frame = 0; frame < chunk.frameCount; frame++) {
        final frameOffset = frame * numChannels;

        for (var channel = 0; channel < numChannels; channel++) {
          final index = frameOffset + channel;

          final inputSample = input[index];

          final outputSample =
              channelFilters[channel].processSample(inputSample);

          output[index] = outputSample;

          statistics.addSample(
            input: inputSample,
            output: outputSample,
          );
        }
      }

      final filteredChunk = FilteredAudioChunk(
        sampleRate: sampleRate,
        numChannels: numChannels,
        startFrame: chunk.startFrame,
        samples: output,
      );

      processedFrames += chunk.frameCount;

      nextExpectedFrame = chunk.endFrameExclusive;

      yield filteredChunk;

      if (expectedFrameCount != null) {
        onProgress?.call(
          processedFrames,
          expectedFrameCount,
        );
      }
    }

    if (expectedFrameCount != null && processedFrames != expectedFrameCount) {
      throw StateError(
        'Incomplete audio stream. '
        'Expected $expectedFrameCount frames, '
        'processed $processedFrames.',
      );
    }

    final expectedSamples = processedFrames * numChannels;

    if (statistics.sampleCount != expectedSamples) {
      throw StateError(
        'Unexpected processed sample count.',
      );
    }

    onCompleted?.call(statistics.build());
  }

  /// Filters an entire PCM WAV recording.
  ///
  /// The source file is opened only for reading.
  Stream<FilteredAudioChunk> filterFile(
    String filePath, {
    required FilterPipelineConfig config,
    int framesPerChunk = 8192,
    AudioFilterProgressCallback? onProgress,
    AudioFilterStatisticsCallback? onCompleted,
  }) async* {
    if (filePath.trim().isEmpty) {
      throw ArgumentError.value(
        filePath,
        'filePath',
        'Audio file path cannot be empty.',
      );
    }

    if (framesPerChunk <= 0) {
      throw ArgumentError.value(
        framesPerChunk,
        'framesPerChunk',
      );
    }

    final fileInfo = await inspectionService.inspectFile(
      filePath,
    );

    if (!fileInfo.hasAudioData) {
      throw StateError(
        'The source WAV file contains no audio.',
      );
    }

    config.validateForSampleRate(
      fileInfo.sampleRate,
    );

    final chunks = decoder.decodeFile(
      filePath,
      framesPerChunk: framesPerChunk,
    );

    yield* filterChunks(
      chunks,
      config: config,
      sampleRate: fileInfo.sampleRate,
      numChannels: fileInfo.numChannels,
      expectedFrameCount: fileInfo.sampleFrameCount,
      onProgress: onProgress,
      onCompleted: onCompleted,
    );
  }
}
