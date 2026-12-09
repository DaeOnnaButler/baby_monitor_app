import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/wav_file_info.dart';
import 'package:fetal_monitoring_app_new/services/audio/wav_inspection_service.dart';

import '../../fixtures/audio/wav_fixture_builder.dart';

void main() {
  const service = WavInspectionService();

  late Directory temporaryDirectory;

  Future<File> createFile(
    List<int> bytes, {
    String name = 'synthetic.wav',
  }) async {
    final file = File(
      '${temporaryDirectory.path}/$name',
    );

    await file.writeAsBytes(
      bytes,
      flush: true,
    );

    return file;
  }

  Future<WavFileInfo> inspect(
    List<int> bytes,
  ) async {
    final file = await createFile(bytes);

    return service.inspectFile(file.path);
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_wav_inspection_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Valid WAV inspection', () {
    test('reads standard mono PCM WAV', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(),
      );

      expect(info.sampleRate, 44100);
      expect(info.numChannels, 1);
      expect(info.bitsPerSample, 16);
      expect(info.byteRate, 88200);
      expect(info.blockAlign, 2);
      expect(info.dataOffset, 44);
      expect(info.dataSizeBytes, 88200);
      expect(info.fileSizeBytes, 88244);
    });

    test('reads stereo PCM WAV', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          numChannels: 2,
        ),
      );

      expect(info.isStereo, isTrue);
      expect(info.blockAlign, 4);
      expect(info.sampleFrameCount, 44100);
      expect(info.totalSampleCount, 88200);
    });

    test('reads 48000 Hz audio', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          sampleRate: 48000,
          frameCount: 48000,
        ),
      );

      expect(info.sampleRate, 48000);
      expect(info.durationSeconds, 1);
    });

    for (final depth in [8, 16, 24, 32]) {
      test('reads $depth-bit PCM', () async {
        final info = await inspect(
          WavFixtureBuilder.pcmWav(
            bitsPerSample: depth,
          ),
        );

        expect(info.bitsPerSample, depth);
        expect(info.bytesPerSample, depth ~/ 8);
      });
    }

    test('calculates fractional duration', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          frameCount: 22050,
        ),
      );

      expect(
        info.duration,
        const Duration(milliseconds: 500),
      );
    });

    test('supports zero-length audio data', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          frameCount: 0,
        ),
      );

      expect(info.hasAudioData, isFalse);
      expect(info.duration, Duration.zero);
    });

    test('inspects valid synthetic sine wave', () async {
      final info = await inspect(
        WavFixtureBuilder.sineWave(
          frequency: 440,
          amplitude: 0.5,
        ),
      );

      expect(info.codec, 'pcm_s16le');
      expect(info.sampleFrameCount, 44100);
      expect(info.durationSeconds, 1);
    });

    test('identifies WAV independently of extension', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
        name: 'synthetic.bin',
      );

      final info = await service.inspectFile(
        file.path,
      );

      expect(info.isPcm, isTrue);
    });

    test('does not modify original bytes', () async {
      final bytes = WavFixtureBuilder.sineWave();

      final file = await createFile(bytes);

      await service.inspectFile(file.path);

      expect(
        await file.readAsBytes(),
        bytes,
      );
    });
  });

  group('WAV chunk navigation', () {
    test('skips unknown chunks before format', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          beforeFormat: [
            WavFixtureBuilder.chunk(
              'JUNK',
              [1, 2, 3, 4],
            ),
          ],
        ),
      );

      expect(info.dataOffset, 56);
    });

    test('skips unknown chunks before audio data', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          beforeData: [
            WavFixtureBuilder.chunk(
              'JUNK',
              [1, 2, 3, 4],
            ),
          ],
        ),
      );

      expect(info.dataOffset, 56);
    });

    test('handles odd-sized chunk padding', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          beforeData: [
            WavFixtureBuilder.chunk(
              'JUNK',
              [1, 2, 3],
            ),
          ],
        ),
      );

      expect(info.dataOffset, 56);
    });

    test('handles multiple optional chunks', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          beforeData: [
            WavFixtureBuilder.chunk(
              'JUNK',
              [1, 2, 3],
            ),
            WavFixtureBuilder.chunk(
              'TEST',
              [4, 5],
            ),
          ],
        ),
      );

      expect(info.dataOffset, 66);
    });

    test('supports chunks after audio data', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          afterData: [
            WavFixtureBuilder.chunk(
              'JUNK',
              [1, 2, 3, 4],
            ),
          ],
        ),
      );

      expect(info.dataOffset, 44);
      expect(info.dataSizeBytes, 88200);
      expect(info.fileSizeBytes, 88256);
    });

    test('supports extended PCM format chunks', () async {
      final format = WavFixtureBuilder.formatChunk();

      final extendedFormat = WavFixtureBuilder.chunk(
        'fmt ',
        [
          ...format.sublist(8),
          0,
          0,
        ],
      );

      final info = await inspect(
        WavFixtureBuilder.riff([
          extendedFormat,
          WavFixtureBuilder.chunk(
            'data',
            [0, 0],
          ),
        ]),
      );

      expect(info.dataOffset, 46);
      expect(info.sampleFrameCount, 1);
    });

    test('handles odd-sized 8-bit audio data', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(
          bitsPerSample: 8,
          frameCount: 3,
        ),
      );

      expect(info.dataSizeBytes, 3);
      expect(info.sampleFrameCount, 3);
      expect(info.fileSizeBytes, 48);
    });
  });

  group('Invalid or unsupported WAV files', () {
    test('rejects missing files', () async {
      await expectLater(
        service.inspectFile(
          '${temporaryDirectory.path}/missing.wav',
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('rejects empty files', () async {
      await expectLater(
        inspect([]),
        throwsFormatException,
      );
    });

    test('rejects incomplete RIFF headers', () async {
      await expectLater(
        inspect('RIFF'.codeUnits),
        throwsFormatException,
      );
    });

    test('rejects incorrect RIFF identifiers', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      bytes.setRange(0, 4, 'TEST'.codeUnits);

      await expectLater(
        inspect(bytes),
        throwsFormatException,
      );
    });

    test('rejects non-WAVE RIFF containers', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      bytes.setRange(8, 12, 'AVI '.codeUnits);

      await expectLater(
        inspect(bytes),
        throwsFormatException,
      );
    });

    test('rejects truncated WAV files', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      await expectLater(
        inspect(
          bytes.sublist(0, bytes.length - 10),
        ),
        throwsFormatException,
      );
    });

    test('rejects invalid RIFF container size', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      ByteData.sublistView(bytes).setUint32(
        4,
        2,
        Endian.little,
      );

      await expectLater(
        inspect(bytes),
        throwsFormatException,
      );
    });

    test('rejects chunks extending beyond RIFF', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      ByteData.sublistView(bytes).setUint32(
        40,
        999999,
        Endian.little,
      );

      await expectLater(
        inspect(bytes),
        throwsFormatException,
      );
    });

    test('rejects missing format chunk', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects missing audio data chunk', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects incomplete format chunk', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.chunk(
              'fmt ',
              [1, 0],
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects duplicate format chunks', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(),
            WavFixtureBuilder.formatChunk(),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects duplicate audio data chunks', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects floating-point WAV encoding', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(
              audioFormatCode: 3,
              bitsPerSample: 32,
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0, 0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects invalid PCM block alignment', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(
              blockAlign: 4,
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0, 0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects invalid PCM byte rate', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(
              byteRate: 100,
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });

    test('rejects incomplete PCM sample frames', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0, 0],
            ),
          ]),
        ),
        throwsFormatException,
      );
    });
  });
}
