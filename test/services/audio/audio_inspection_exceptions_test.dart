import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/core/audio/audio_inspection_exceptions.dart';
import 'package:fetal_monitoring_app_new/services/audio/wav_inspection_service.dart';
import 'package:fetal_monitoring_app_new/models/audio/wav_file_info.dart';

import '../../fixtures/audio/wav_fixture_builder.dart';

void main() {
  const service = WavInspectionService();

  late Directory temporaryDirectory;

  Future<WavFileInfo> inspect(List<int> bytes) async {
    final file = File(
      '${temporaryDirectory.path}/synthetic.wav',
    );

    await file.writeAsBytes(bytes, flush: true);

    return service.inspectFile(file.path);
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_typed_exceptions_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Exception compatibility', () {
    test('unsupported format extends FormatException', () {
      const exception = UnsupportedAudioFormatException(
        'Unsupported encoding.',
      );

      expect(exception, isA<FormatException>());
    });

    test('invalid structure extends FormatException', () {
      const exception = InvalidAudioStructureException(
        'Invalid structure.',
      );

      expect(exception, isA<FormatException>());
    });

    test('unsupported exception preserves message', () {
      const exception = UnsupportedAudioFormatException(
        'Unsupported encoding.',
      );

      expect(
        exception.message,
        'Unsupported encoding.',
      );
    });

    test('invalid structure preserves message', () {
      const exception = InvalidAudioStructureException(
        'Invalid RIFF size.',
      );

      expect(
        exception.message,
        'Invalid RIFF size.',
      );
    });

    test('unsupported encoding is not invalid structure', () {
      const exception = UnsupportedAudioFormatException(
        'Unsupported encoding.',
      );

      expect(
        exception,
        isNot(isA<InvalidAudioStructureException>()),
      );
    });

    test('invalid structure is not unsupported encoding', () {
      const exception = InvalidAudioStructureException(
        'Invalid structure.',
      );

      expect(
        exception,
        isNot(isA<UnsupportedAudioFormatException>()),
      );
    });
  });

  group('Unsupported WAV encodings', () {
    final encodings = <int, String>{
      2: 'ADPCM',
      3: 'IEEE floating point',
      6: 'A-law',
      7: 'Mu-law',
      17: 'IMA ADPCM',
      65534: 'WAVE_FORMAT_EXTENSIBLE',
    };

    for (final entry in encodings.entries) {
      test(
        'classifies ${entry.value} as unsupported',
        () async {
          final bytes = WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(
              audioFormatCode: entry.key,
            ),
            WavFixtureBuilder.chunk(
              'data',
              [0, 0, 0, 0],
            ),
          ]);

          await expectLater(
            inspect(bytes),
            throwsA(
              isA<UnsupportedAudioFormatException>(),
            ),
          );
        },
      );
    }
  });

  group('Unsupported WAV containers', () {
    for (final identifier in [
      'RIFX',
      'RF64',
      'BW64',
    ]) {
      test(
        'classifies $identifier as unsupported',
        () async {
          final bytes = WavFixtureBuilder.pcmWav();

          bytes.setRange(
            0,
            4,
            identifier.codeUnits,
          );

          await expectLater(
            inspect(bytes),
            throwsA(
              isA<UnsupportedAudioFormatException>(),
            ),
          );
        },
      );
    }
  });

  group('Invalid WAV structures', () {
    test('classifies empty file as invalid', () async {
      await expectLater(
        inspect([]),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies truncated header as invalid', () async {
      await expectLater(
        inspect('RIFF'.codeUnits),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies incorrect identifier as invalid', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      bytes.setRange(
        0,
        4,
        'TEST'.codeUnits,
      );

      await expectLater(
        inspect(bytes),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies incorrect WAVE signature as invalid', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      bytes.setRange(
        8,
        12,
        'TEST'.codeUnits,
      );

      await expectLater(
        inspect(bytes),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies invalid RIFF size as invalid', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      ByteData.sublistView(bytes).setUint32(
        4,
        2,
        Endian.little,
      );

      await expectLater(
        inspect(bytes),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies truncated audio data as invalid', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      await expectLater(
        inspect(
          bytes.sublist(0, bytes.length - 10),
        ),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies missing format chunk as invalid', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.chunk(
              'data',
              [0, 0],
            ),
          ]),
        ),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies missing data chunk as invalid', () async {
      await expectLater(
        inspect(
          WavFixtureBuilder.riff([
            WavFixtureBuilder.formatChunk(),
          ]),
        ),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies duplicate format chunks as invalid', () async {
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
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies duplicate data chunks as invalid', () async {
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
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies incorrect block alignment as invalid', () async {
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
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies incorrect byte rate as invalid', () async {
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
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('classifies incomplete sample frames as invalid', () async {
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
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });
  });

  group('Regression and filesystem behavior', () {
    test('valid PCM remains supported', () async {
      final info = await inspect(
        WavFixtureBuilder.pcmWav(),
      );

      expect(info.isPcm, isTrue);
      expect(info.sampleRate, 44100);
      expect(info.bitsPerSample, 16);
    });

    test('missing file remains a filesystem error', () async {
      await expectLater(
        service.inspectFile(
          '${temporaryDirectory.path}/missing.wav',
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('unsupported files are not modified', () async {
      final bytes = WavFixtureBuilder.riff([
        WavFixtureBuilder.formatChunk(
          audioFormatCode: 3,
          bitsPerSample: 32,
        ),
        WavFixtureBuilder.chunk(
          'data',
          [0, 0, 0, 0],
        ),
      ]);

      await expectLater(
        inspect(bytes),
        throwsA(
          isA<UnsupportedAudioFormatException>(),
        ),
      );

      final file = File(
        '${temporaryDirectory.path}/synthetic.wav',
      );

      expect(
        await file.readAsBytes(),
        bytes,
      );
    });

    test('invalid files are not modified', () async {
      final bytes = [1, 2, 3, 4];

      await expectLater(
        inspect(bytes),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );

      final file = File(
        '${temporaryDirectory.path}/synthetic.wav',
      );

      expect(
        await file.readAsBytes(),
        bytes,
      );
    });
  });
}
