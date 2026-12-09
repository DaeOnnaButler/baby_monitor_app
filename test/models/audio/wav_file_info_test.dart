import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/wav_file_info.dart';

void main() {
  WavFileInfo createInfo({
    int audioFormatCode = 1,
    int sampleRate = 44100,
    int numChannels = 1,
    int bitsPerSample = 16,
    int? byteRate,
    int? blockAlign,
    int dataOffset = 44,
    int? dataSizeBytes,
    int? fileSizeBytes,
  }) {
    final alignment = blockAlign ?? numChannels * (bitsPerSample ~/ 8);

    final rate = byteRate ?? sampleRate * alignment;

    final dataSize = dataSizeBytes ?? rate;

    return WavFileInfo(
      audioFormatCode: audioFormatCode,
      sampleRate: sampleRate,
      numChannels: numChannels,
      bitsPerSample: bitsPerSample,
      byteRate: rate,
      blockAlign: alignment,
      dataOffset: dataOffset,
      dataSizeBytes: dataSize,
      fileSizeBytes: fileSizeBytes ?? dataOffset + dataSize,
    );
  }

  group('WAV technical properties', () {
    test('supports integer PCM audio', () {
      expect(createInfo().isPcm, isTrue);
    });

    test('identifies mono audio', () {
      expect(createInfo().isMono, isTrue);
      expect(createInfo().isStereo, isFalse);
    });

    test('identifies stereo audio', () {
      final info = createInfo(numChannels: 2);

      expect(info.isStereo, isTrue);
      expect(info.isMono, isFalse);
    });

    test('supports multichannel audio', () {
      final info = createInfo(numChannels: 4);

      expect(info.numChannels, 4);
      expect(info.isMono, isFalse);
      expect(info.isStereo, isFalse);
    });

    test('calculates bytes per sample', () {
      expect(createInfo().bytesPerSample, 2);
    });

    test('calculates bytes per mono frame', () {
      expect(createInfo().bytesPerFrame, 2);
    });

    test('calculates bytes per stereo frame', () {
      expect(
        createInfo(numChannels: 2).bytesPerFrame,
        4,
      );
    });

    test('calculates mono PCM bit rate', () {
      expect(createInfo().bitRate, 705600);
    });

    test('calculates stereo PCM bit rate', () {
      expect(
        createInfo(numChannels: 2).bitRate,
        1411200,
      );
    });

    test('calculates Nyquist frequency', () {
      expect(
        createInfo().nyquistFrequency,
        22050,
      );
    });

    test('supports alternative sample rates', () {
      final info = createInfo(sampleRate: 48000);

      expect(info.nyquistFrequency, 24000);
      expect(info.byteRate, 96000);
    });

    test('calculates audio data end offset', () {
      expect(createInfo().dataEndOffset, 88244);
    });

    test('supports audio data beyond byte 44', () {
      final info = createInfo(dataOffset: 100);

      expect(info.dataOffset, 100);
      expect(info.dataEndOffset, 88300);
    });

    test('calculates decimal file size', () {
      expect(
        createInfo().fileSizeMegabytes,
        closeTo(0.088244, 0.0000001),
      );
    });

    test('calculates decimal audio data size', () {
      expect(
        createInfo().audioDataMegabytes,
        closeTo(0.0882, 0.0000001),
      );
    });
  });

  group('PCM bit depths and codecs', () {
    test('supports unsigned 8-bit PCM', () {
      final info = createInfo(bitsPerSample: 8);

      expect(info.codec, 'pcm_u8');
      expect(info.bytesPerSample, 1);
    });

    test('supports signed 16-bit PCM', () {
      final info = createInfo(bitsPerSample: 16);

      expect(info.codec, 'pcm_s16le');
      expect(info.bytesPerSample, 2);
    });

    test('supports signed 24-bit PCM', () {
      final info = createInfo(bitsPerSample: 24);

      expect(info.codec, 'pcm_s24le');
      expect(info.bytesPerSample, 3);
    });

    test('supports signed 32-bit PCM', () {
      final info = createInfo(bitsPerSample: 32);

      expect(info.codec, 'pcm_s32le');
      expect(info.bytesPerSample, 4);
    });
  });

  group('Sample counts and duration', () {
    test('calculates mono sample frame count', () {
      expect(createInfo().sampleFrameCount, 44100);
    });

    test('calculates stereo sample frame count', () {
      final info = createInfo(numChannels: 2);

      expect(info.sampleFrameCount, 44100);
    });

    test('calculates total stereo sample count', () {
      final info = createInfo(numChannels: 2);

      expect(info.totalSampleCount, 88200);
    });

    test('calculates one-second duration', () {
      expect(
        createInfo().duration,
        const Duration(seconds: 1),
      );
    });

    test('calculates fractional duration', () {
      final info = createInfo(
        dataSizeBytes: 44100,
      );

      expect(
        info.duration,
        const Duration(milliseconds: 500),
      );
    });

    test('calculates longer recording duration', () {
      final info = createInfo(
        dataSizeBytes: 88200 * 60,
      );

      expect(
        info.duration,
        const Duration(minutes: 1),
      );
    });

    test('supports zero audio data', () {
      final info = createInfo(dataSizeBytes: 0);

      expect(info.hasAudioData, isFalse);
      expect(info.sampleFrameCount, 0);
      expect(info.duration, Duration.zero);
    });

    test('identifies nonempty audio data', () {
      expect(createInfo().hasAudioData, isTrue);
    });
  });

  group('WAV validation', () {
    test('rejects unsupported encoding', () {
      expect(
        () => createInfo(audioFormatCode: 3),
        throwsArgumentError,
      );
    });

    test('rejects zero sample rate', () {
      expect(
        () => createInfo(sampleRate: 0),
        throwsArgumentError,
      );
    });

    test('rejects negative sample rate', () {
      expect(
        () => createInfo(sampleRate: -44100),
        throwsArgumentError,
      );
    });

    test('rejects zero channels', () {
      expect(
        () => createInfo(numChannels: 0),
        throwsArgumentError,
      );
    });

    test('rejects negative channels', () {
      expect(
        () => createInfo(numChannels: -1),
        throwsArgumentError,
      );
    });

    test('rejects unsupported bit depth', () {
      expect(
        () => createInfo(bitsPerSample: 12),
        throwsArgumentError,
      );
    });

    test('rejects invalid block alignment', () {
      expect(
        () => createInfo(blockAlign: 4),
        throwsArgumentError,
      );
    });

    test('rejects invalid byte rate', () {
      expect(
        () => createInfo(byteRate: 100),
        throwsArgumentError,
      );
    });

    test('rejects zero byte rate', () {
      expect(
        () => createInfo(byteRate: 0),
        throwsArgumentError,
      );
    });

    test('rejects an undersized WAV file', () {
      expect(
        () => createInfo(fileSizeBytes: 20),
        throwsArgumentError,
      );
    });

    test('rejects an invalid data offset', () {
      expect(
        () => createInfo(dataOffset: 20),
        throwsArgumentError,
      );
    });

    test('rejects an unaligned data offset', () {
      expect(
        () => createInfo(dataOffset: 45),
        throwsArgumentError,
      );
    });

    test('rejects negative audio data size', () {
      expect(
        () => createInfo(dataSizeBytes: -2),
        throwsArgumentError,
      );
    });

    test('rejects incomplete sample frames', () {
      expect(
        () => createInfo(dataSizeBytes: 101),
        throwsArgumentError,
      );
    });

    test('rejects incomplete stereo sample frames', () {
      expect(
        () => createInfo(
          numChannels: 2,
          dataSizeBytes: 102,
        ),
        throwsArgumentError,
      );
    });

    test('rejects audio extending beyond the file', () {
      expect(
        () => createInfo(fileSizeBytes: 100),
        throwsArgumentError,
      );
    });

    test('allows additional bytes after audio data', () {
      final info = createInfo(
        fileSizeBytes: 88344,
      );

      expect(info.dataEndOffset, 88244);
      expect(info.fileSizeBytes, 88344);
    });
  });
}
