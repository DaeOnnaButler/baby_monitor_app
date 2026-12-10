import 'dart:math' as math;

import '../../models/audio/waveform_data.dart';

import 'pcm_decoder_service.dart';
import 'wav_inspection_service.dart';

/// Generates measured waveform previews from PCM WAV files.
///
/// Original samples are never modified.
class WaveformGenerationService {
  final PcmDecoderService _decoder;
  final WavInspectionService _inspectionService;

  const WaveformGenerationService({
    PcmDecoderService decoder = const PcmDecoderService(),
    WavInspectionService inspectionService = const WavInspectionService(),
  })  : _decoder = decoder,
        _inspectionService = inspectionService;

  static const int defaultPointCount = 300;

  static const int maximumPointCount = 4096;

  Future<WaveformData> generateWaveform(
    String filePath, {
    int targetPointCount = defaultPointCount,
    int channelIndex = 0,
  }) async {
    if (targetPointCount <= 0 || targetPointCount > maximumPointCount) {
      throw ArgumentError(
        'Invalid waveform point count.',
      );
    }

    final info = await _inspectionService.inspectFile(filePath);

    if (channelIndex < 0 || channelIndex >= info.numChannels) {
      throw RangeError('Invalid waveform channel.');
    }

    final totalFrames = info.sampleFrameCount;

    if (totalFrames == 0) {
      return WaveformData(
        sampleRate: info.sampleRate,
        numChannels: info.numChannels,
        channelIndex: channelIndex,
        totalFrames: 0,
        points: [],
      );
    }

    final pointCount = math.min(
      targetPointCount,
      totalFrames,
    );

    final points = <WaveformPoint>[];

    var processedFrames = 0;
    var intervalStart = 0;
    var intervalFrames = 0;

    var minimum = double.infinity;
    var maximum = double.negativeInfinity;
    var sumSquares = 0.0;

    await for (final block in _decoder.decodeFile(
      filePath,
      frameCount: totalFrames,
    )) {
      if (block.startFrame != processedFrames ||
          block.sampleRate != info.sampleRate ||
          block.numChannels != info.numChannels ||
          block.bitsPerSample != info.bitsPerSample ||
          block.fileInfo.sampleFrameCount != totalFrames ||
          block.fileInfo.dataOffset != info.dataOffset ||
          block.fileInfo.fileSizeBytes != info.fileSizeBytes) {
        throw StateError(
          'Audio properties changed during waveform generation.',
        );
      }

      for (var frame = 0; frame < block.frameCount; frame++) {
        final sample = block.sampleAt(
          frame: frame,
          channel: channelIndex,
        );

        minimum = math.min(minimum, sample);
        maximum = math.max(maximum, sample);

        sumSquares += sample * sample;

        intervalFrames++;
        processedFrames++;

        final intervalEnd = ((points.length + 1) * totalFrames) ~/ pointCount;

        if (processedFrames == intervalEnd) {
          final rms = math.sqrt(
            sumSquares / intervalFrames,
          );

          points.add(
            WaveformPoint(
              startFrame: intervalStart,
              frameCount: intervalFrames,
              minimum: minimum,
              maximum: maximum,
              rms: rms,
            ),
          );

          intervalStart = processedFrames;
          intervalFrames = 0;

          minimum = double.infinity;
          maximum = double.negativeInfinity;
          sumSquares = 0.0;
        }
      }
    }

    if (processedFrames != totalFrames ||
        points.length != pointCount ||
        intervalFrames != 0) {
      throw StateError(
        'Waveform generation did not finish correctly.',
      );
    }

    return WaveformData(
      sampleRate: info.sampleRate,
      numChannels: info.numChannels,
      channelIndex: channelIndex,
      totalFrames: totalFrames,
      points: points,
    );
  }
}
