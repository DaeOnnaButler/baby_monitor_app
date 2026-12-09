import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/core/audio/audio_inspection_exceptions.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_metadata_inspection_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_integrity_service.dart';

import '../../fixtures/audio/wav_fixture_builder.dart';

void main() {
  const service = AudioMetadataInspectionService();
  const integrity = AudioIntegrityService();

  late Directory temporaryDirectory;

  Future<File> createFile(
    List<int> bytes, {
    String name = 'synthetic.wav',
  }) async {
    final file = File(
      '${temporaryDirectory.path}/$name',
    );

    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  List<int> unsupportedWav() {
    return WavFixtureBuilder.riff([
      WavFixtureBuilder.formatChunk(
        audioFormatCode: 3,
        bitsPerSample: 32,
      ),
      WavFixtureBuilder.chunk(
        'data',
        [0, 0, 0, 0],
      ),
    ]);
  }

  List<int> malformedWav() {
    return WavFixtureBuilder.pcmWav().sublist(0, 20);
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_non_destructive_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Successful non-destructive inspection', () {
    test('valid WAV receives inspected status', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.inspected,
      );
    });

    test('valid WAV retains measured properties', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(
          sampleRate: 48000,
          numChannels: 2,
        ),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.sampleRate, 48000);
      expect(metadata.numChannels, 2);
      expect(metadata.bitsPerSample, 16);
      expect(metadata.codec, 'pcm_s16le');
    });

    test('successful inspection records timestamps', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.inspectedAt, isNotNull);
      expect(metadata.inspectionAttemptedAt, isNotNull);
      expect(metadata.inspectionMessage, isNull);
    });

    test('successful inspection preserves original bytes', () async {
      final bytes = WavFixtureBuilder.sineWave();
      final file = await createFile(bytes);

      await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(await file.readAsBytes(), bytes);
    });
  });

  group('Unsupported audio preservation', () {
    test('unsupported encoding receives unsupported status', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.unsupportedFormat,
      );
    });

    test('unsupported WAV retains recognized container', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.detectedFormat, AudioFormat.wav);
    });

    test('unsupported WAV has no measured properties', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.duration, isNull);
    });

    test('unsupported WAV retains explanation', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.inspectionMessage,
        contains('Unsupported WAV encoding'),
      );
    });

    test('unsupported WAV records attempt but not success', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.inspectionAttemptedAt, isNotNull);
      expect(metadata.inspectedAt, isNull);
      expect(metadata.hasSuccessfulInspection, isFalse);
    });

    test('unsupported WAV preserves original bytes', () async {
      final bytes = unsupportedWav();
      final file = await createFile(bytes);

      await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(await file.readAsBytes(), bytes);
    });

    test('unknown formats remain unidentified', () async {
      final file = await createFile(
        [1, 2, 3, 4],
        name: 'unknown.bin',
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.unknown,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.unsupportedFormat,
      );
    });

    for (final identifier in [
      'RIFX',
      'RF64',
      'BW64',
    ]) {
      test('preserves unsupported $identifier container', () async {
        final bytes = WavFixtureBuilder.pcmWav();

        bytes.setRange(
          0,
          4,
          identifier.codeUnits,
        );

        final file = await createFile(bytes);

        final metadata = await service.inspectFile(
          file.path,
          strict: false,
        );

        expect(
          metadata.inspectionStatus,
          AudioInspectionStatus.unsupportedFormat,
        );

        expect(
          metadata.detectedFormat,
          AudioFormat.wav,
        );

        expect(
          await file.readAsBytes(),
          bytes,
        );
      });
    }
  });

  group('Malformed audio preservation', () {
    test('malformed WAV receives invalid status', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.invalidAudio,
      );
    });

    test('malformed WAV retains recognized signature', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.wav,
      );
    });

    test('malformed WAV retains error explanation', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.hasInspectionMessage, isTrue);
    });

    test('malformed WAV has no successful inspection', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.inspectedAt, isNull);
      expect(metadata.hasSuccessfulInspection, isFalse);
      expect(metadata.inspectionAttemptedAt, isNotNull);
    });

    test('malformed WAV preserves original bytes', () async {
      final bytes = malformedWav();
      final file = await createFile(bytes);

      await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(await file.readAsBytes(), bytes);
    });

    test('malformed WAV clears stale technical properties', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
        existingMetadata: AudioMetadata(
          sampleRate: 44100,
          numChannels: 1,
          bitsPerSample: 16,
          codec: 'pcm_s16le',
          inspectedAt: DateTime.utc(2026),
        ),
      );

      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.inspectedAt, isNull);
    });
  });

  group('Acquisition and integrity preservation', () {
    test('preserves acquisition source', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
        existingMetadata: AudioMetadata(
          source: AudioSource.externalImport,
        ),
      );

      expect(
        metadata.source,
        AudioSource.externalImport,
      );
    });

    test('preserves original filename', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
        existingMetadata: AudioMetadata(
          originalFileName: 'external_recording.wav',
        ),
      );

      expect(
        metadata.originalFileName,
        'external_recording.wav',
      );
    });

    test('preserves requested settings', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final requested = <String, Object?>{
        'sampleRate': 44100,
        'numChannels': 1,
      };

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
        existingMetadata: AudioMetadata(
          requestedSettings: requested,
        ),
      );

      expect(metadata.requestedSettings, requested);
    });

    test('unsupported WAV retains actual checksum', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      final checksum = await integrity.calculateFileChecksum(
        file.path,
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(metadata.sha256Checksum, checksum);
    });

    test('malformed WAV retains actual file size', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      expect(
        metadata.fileSizeBytes,
        await file.length(),
      );
    });

    test('checksum mismatch still rejects inspection', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          strict: false,
          existingMetadata: AudioMetadata(
            sha256Checksum: List.filled(64, '0').join(),
          ),
        ),
        throwsStateError,
      );
    });

    test('file size mismatch still rejects inspection', () async {
      final file = await createFile(
        malformedWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          strict: false,
          existingMetadata: AudioMetadata(
            fileSizeBytes: 1,
          ),
        ),
        throwsStateError,
      );
    });

    test('empty files still reject inspection', () async {
      final file = await createFile([]);

      await expectLater(
        service.inspectFile(
          file.path,
          strict: false,
        ),
        throwsFormatException,
      );
    });

    test('missing files still produce filesystem errors', () async {
      await expectLater(
        service.inspectFile(
          '${temporaryDirectory.path}/missing.wav',
          strict: false,
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('inspection limitations survive JSON round trip', () async {
      final file = await createFile(
        malformedWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: false,
      );

      final restored = AudioMetadata.fromJson(
        metadata.toJson(),
      );

      expect(restored.toJson(), metadata.toJson());
    });
  });

  group('Strict inspection compatibility', () {
    test('strict mode rejects unsupported encoding', () async {
      final file = await createFile(
        unsupportedWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          strict: true,
        ),
        throwsA(
          isA<UnsupportedAudioFormatException>(),
        ),
      );
    });

    test('strict mode rejects malformed WAV', () async {
      final file = await createFile(
        malformedWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          strict: true,
        ),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('strict mode remains the default', () async {
      final file = await createFile(
        malformedWav(),
      );

      await expectLater(
        service.inspectFile(file.path),
        throwsA(
          isA<InvalidAudioStructureException>(),
        ),
      );
    });

    test('strict mode accepts valid PCM WAV', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      final metadata = await service.inspectFile(
        file.path,
        strict: true,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.inspected,
      );
    });
  });
}
