import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../models/audio/pcm_audio_data.dart';
import '../../core/audio/audio_inspection_exceptions.dart';

import 'wav_inspection_service.dart';

/// Decodes supported integer PCM WAV files.
///
/// Reads bounded blocks without modifying the original
/// recording or loading the entire file into memory.
class PcmDecoderService {
  final WavInspectionService _inspectionService;

  const PcmDecoderService({
    WavInspectionService inspectionService = const WavInspectionService(),
  }) : _inspectionService = inspectionService;

  static const int defaultFramesPerChunk = 8192;

  static const int maximumSamplesPerChunk = 1048576;

  /// Streams decoded audio in frame-aligned blocks.
  ///
  /// startFrame is relative to the original recording.
  ///
  /// frameCount may be omitted to decode through
  /// the end of the recording.
  Stream<PcmAudioData> decodeFile(
    String filePath, {
    int startFrame = 0,
    int? frameCount,
    int framesPerChunk = defaultFramesPerChunk,
  }) async* {
    if (startFrame < 0) {
      throw ArgumentError(
        'Starting frame cannot be negative.',
      );
    }

    if (frameCount != null && frameCount < 0) {
      throw ArgumentError(
        'Frame count cannot be negative.',
      );
    }

    if (framesPerChunk <= 0) {
      throw ArgumentError(
        'Frames per chunk must be positive.',
      );
    }

    final info = await _inspectionService.inspectFile(filePath);

    if (startFrame > info.sampleFrameCount) {
      throw RangeError(
        'Starting frame exceeds the recording.',
      );
    }

    final availableFrames = info.sampleFrameCount - startFrame;

    final requestedFrames = frameCount ?? availableFrames;

    if (requestedFrames > availableFrames) {
      throw RangeError(
        'Requested frames exceed the recording.',
      );
    }

    if (requestedFrames == 0) {
      return;
    }

    if (info.numChannels > maximumSamplesPerChunk) {
      throw const UnsupportedAudioFormatException(
        'Audio channel count exceeds decoder limits.',
      );
    }

    final boundedFramesPerChunk = math.min(
      framesPerChunk,
      maximumSamplesPerChunk ~/ info.numChannels,
    );

    final reader = await File(filePath).open(
      mode: FileMode.read,
    );

    try {
      if (await reader.length() != info.fileSizeBytes) {
        throw const InvalidAudioStructureException(
          'Audio file changed after inspection.',
        );
      }

      final initialOffset = info.dataOffset + startFrame * info.blockAlign;

      await reader.setPosition(initialOffset);

      var currentFrame = startFrame;
      var remainingFrames = requestedFrames;

      while (remainingFrames > 0) {
        final framesToRead = math.min(
          remainingFrames,
          boundedFramesPerChunk,
        );

        final bytesToRead = framesToRead * info.blockAlign;

        final bytes = await _readExactly(
          reader,
          bytesToRead,
        );

        final samples = decodeSamples(
          bytes,
          bitsPerSample: info.bitsPerSample,
        );

        yield PcmAudioData(
          fileInfo: info,
          startFrame: currentFrame,
          samples: samples,
        );

        currentFrame += framesToRead;
        remainingFrames -= framesToRead;
      }
    } finally {
      await reader.close();
    }
  }

  /// Decodes a bounded block of integer PCM bytes.
  ///
  /// Channel ordering is preserved.
  Float64List decodeSamples(
    Uint8List bytes, {
    required int bitsPerSample,
  }) {
    if (![8, 16, 24, 32].contains(bitsPerSample)) {
      throw ArgumentError(
        'Unsupported PCM bit depth.',
      );
    }

    final bytesPerSample = bitsPerSample ~/ 8;

    if (bytes.length % bytesPerSample != 0) {
      throw const InvalidAudioStructureException(
        'PCM data contains an incomplete sample.',
      );
    }

    final sampleCount = bytes.length ~/ bytesPerSample;

    if (sampleCount > maximumSamplesPerChunk) {
      throw ArgumentError(
        'PCM block exceeds the decoder memory limit.',
      );
    }

    final result = Float64List(sampleCount);

    final data = ByteData.sublistView(bytes);

    for (var i = 0; i < sampleCount; i++) {
      final offset = i * bytesPerSample;

      switch (bitsPerSample) {
        case 8:
          result[i] = (data.getUint8(offset) - 128) / 128;
          break;

        case 16:
          result[i] = data.getInt16(
                offset,
                Endian.little,
              ) /
              32768;
          break;

        case 24:
          var value = data.getUint8(offset) |
              (data.getUint8(offset + 1) << 8) |
              (data.getUint8(offset + 2) << 16);

          // Sign-extend the 24-bit integer.
          if ((value & 0x800000) != 0) {
            value -= 0x1000000;
          }

          result[i] = value / 8388608;
          break;

        case 32:
          result[i] = data.getInt32(
                offset,
                Endian.little,
              ) /
              2147483648;
          break;
      }
    }

    return result;
  }

  Future<Uint8List> _readExactly(
    RandomAccessFile reader,
    int count,
  ) async {
    final result = Uint8List(count);

    var offset = 0;

    while (offset < count) {
      final bytesRead = await reader.readInto(
        result,
        offset,
        count,
      );

      if (bytesRead == 0) {
        throw const InvalidAudioStructureException(
          'Unexpected end of PCM audio data.',
        );
      }

      offset += bytesRead;
    }

    return result;
  }
}
