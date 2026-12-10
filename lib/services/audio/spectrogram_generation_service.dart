import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/audio/dsp/streaming_stft.dart';
import '../../models/audio/spectrogram_config.dart';
import '../../models/audio/spectrogram_data.dart';
import '../../models/audio/stft_config.dart';
import 'pcm_decoder_service.dart';
import 'wav_inspection_service.dart';

class SpectrogramGenerationService {
  final PcmDecoderService decoder;
  final WavInspectionService inspectionService;
  final StreamingStft stft;

  const SpectrogramGenerationService({
    this.decoder = const PcmDecoderService(),
    this.inspectionService = const WavInspectionService(),
    this.stft = const StreamingStft(),
  });

  static const double spectralFloorDb = -160.0;

  int calculateFrameCount(
    int totalSamples,
    StftConfig config,
  ) {
    if (totalSamples < 0) {
      throw ArgumentError.value(
        totalSamples,
        'totalSamples',
      );
    }

    if (totalSamples == 0) return 0;

    if (totalSamples <= config.windowSize) {
      return 1;
    }

    final remaining = totalSamples - config.windowSize;

    return 1 + (remaining + config.hopSize - 1) ~/ config.hopSize;
  }

  Future<SpectrogramData> generateSpectrogram(
    String filePath, {
    SpectrogramConfig? config,
    int channelIndex = 0,
  }) async {
    final settings = config ?? SpectrogramConfig();

    final info = await inspectionService.inspectFile(filePath);

    final totalSamples = info.sampleFrameCount;
    final sampleRate = info.sampleRate;

    if (totalSamples <= 0) {
      throw StateError(
        'Recording contains no audio samples.',
      );
    }

    if (channelIndex < 0 || channelIndex >= info.numChannels) {
      throw ArgumentError.value(
        channelIndex,
        'channelIndex',
      );
    }

    final stftConfig = settings.stftConfig;

    final originalFrameCount = calculateFrameCount(
      totalSamples,
      stftConfig,
    );

    final frequencyResolution = stftConfig.frequencyResolution(sampleRate);

    final minimumFrequency = settings.minimumFrequencyHz;

    final maximumFrequency = settings.effectiveMaximumFrequency(
      sampleRate,
    );

    final firstFrequencyBin = (minimumFrequency / frequencyResolution).ceil();

    final lastFrequencyBin = math.min(
      stftConfig.frequencyBinCount - 1,
      (maximumFrequency / frequencyResolution).floor(),
    );

    final selectedFrequencyCount = lastFrequencyBin - firstFrequencyBin + 1;

    if (selectedFrequencyCount <= 0) {
      throw ArgumentError(
        'No FFT bins fall within the requested '
        'frequency range.',
      );
    }

    final timeBinCount = math.min(
      originalFrameCount,
      settings.maximumTimeBins,
    );

    final frequencyBinCount = math.min(
      selectedFrequencyCount,
      settings.maximumFrequencyBins,
    );

    final matrix = Float32List(
      timeBinCount * frequencyBinCount,
    );

    matrix.fillRange(
      0,
      matrix.length,
      spectralFloorDb,
    );

    // Map original FFT bins into display bins.
    final frequencyMapping = Int32List(
      selectedFrequencyCount,
    );

    for (var i = 0; i < selectedFrequencyCount; i++) {
      frequencyMapping[i] = i * frequencyBinCount ~/ selectedFrequencyCount;
    }

    final sampleBlocks = decoder.decodeFile(filePath).map((block) {
      if (block.sampleRate != sampleRate ||
          block.numChannels != info.numChannels ||
          block.bitsPerSample != info.bitsPerSample) {
        throw StateError(
          'Audio properties changed during decoding.',
        );
      }

      return block.channelSamples(channelIndex);
    });

    var processedFrames = 0;

    await for (final frame in stft.analyze(
      sampleBlocks,
      sampleRate: sampleRate,
      config: stftConfig,
    )) {
      if (processedFrames >= originalFrameCount ||
          frame.frameIndex != processedFrames) {
        throw StateError(
          'Unexpected STFT frame sequence.',
        );
      }

      final timeBin = frame.frameIndex * timeBinCount ~/ originalFrameCount;

      final offset = timeBin * frequencyBinCount;

      for (var i = 0; i < selectedFrequencyCount; i++) {
        final originalBin = firstFrequencyBin + i;

        final db = frame.amplitudeDbfsAt(
          originalBin,
          floorDb: spectralFloorDb,
        );

        final index = offset + frequencyMapping[i];

        if (db > matrix[index]) {
          matrix[index] = db;
        }
      }

      processedFrames++;
    }

    if (processedFrames != originalFrameCount) {
      throw StateError(
        'Unexpected number of STFT frames. '
        'Expected $originalFrameCount, '
        'received $processedFrames.',
      );
    }

    final timeEdges = Float64List(timeBinCount + 1);

    timeEdges[0] = 0.0;
    timeEdges[timeBinCount] = totalSamples / sampleRate;

    for (var i = 1; i < timeBinCount; i++) {
      final firstFrameInGroup =
          (i * originalFrameCount + timeBinCount - 1) ~/ timeBinCount;

      timeEdges[i] = ((firstFrameInGroup - 0.5) * stftConfig.hopSize +
              (stftConfig.windowSize - 1) / 2) /
          sampleRate;
    }

    final frequencyEdges = Float64List(frequencyBinCount + 1);

    frequencyEdges[0] = minimumFrequency;
    frequencyEdges[frequencyBinCount] = maximumFrequency;

    for (var i = 1; i < frequencyBinCount; i++) {
      final firstBinInGroup =
          (i * selectedFrequencyCount + frequencyBinCount - 1) ~/
              frequencyBinCount;

      frequencyEdges[i] =
          (firstFrequencyBin + firstBinInGroup - 0.5) * frequencyResolution;
    }

    return SpectrogramData(
      sampleRate: sampleRate,
      numChannels: info.numChannels,
      channelIndex: channelIndex,
      totalSamples: totalSamples,
      originalStftFrameCount: originalFrameCount,
      config: settings,
      timeEdges: timeEdges,
      frequencyEdges: frequencyEdges,
      values: matrix,
    );
  }
}
