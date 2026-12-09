import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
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

  Future<AudioMetadata> inspectWav({
    int sampleRate = 44100,
    int numChannels = 1,
    int bitsPerSample = 16,
    int frameCount = 44100,
    AudioMetadata? existingMetadata,
  }) async {
    final file = await createFile(
      WavFixtureBuilder.pcmWav(
        sampleRate: sampleRate,
        numChannels: numChannels,
        bitsPerSample: bitsPerSample,
        frameCount: frameCount,
      ),
    );

    return service.inspectFile(
      file.path,
      existingMetadata: existingMetadata,
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_metadata_inspection_',
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Measured WAV properties', () {
    test('detects WAV format', () async {
      final metadata = await inspectWav();

      expect(
        metadata.detectedFormat,
        AudioFormat.wav,
      );
    });

    test('extracts actual sample rate', () async {
      final metadata = await inspectWav(
        sampleRate: 48000,
      );

      expect(metadata.sampleRate, 48000);
    });

    test('extracts actual channel count', () async {
      final metadata = await inspectWav(
        numChannels: 2,
      );

      expect(metadata.numChannels, 2);
      expect(metadata.isStereo, isTrue);
    });

    for (final depth in [8, 16, 24, 32]) {
      test('extracts $depth-bit PCM depth', () async {
        final metadata = await inspectWav(
          bitsPerSample: depth,
        );

        expect(metadata.bitsPerSample, depth);
      });
    }

    test('extracts PCM codec', () async {
      final metadata = await inspectWav();

      expect(metadata.codec, 'pcm_s16le');
    });

    test('calculates actual PCM bit rate', () async {
      final metadata = await inspectWav(
        sampleRate: 48000,
        numChannels: 2,
      );

      expect(metadata.bitRate, 1536000);
    });

    test('calculates actual duration', () async {
      final metadata = await inspectWav(
        frameCount: 22050,
      );

      expect(
        metadata.duration,
        const Duration(milliseconds: 500),
      );
    });

    test('records successful inspection time', () async {
      final metadata = await inspectWav();

      expect(metadata.inspectedAt, isNotNull);
      expect(metadata.hasBeenInspected, isTrue);
      expect(metadata.inspectedAt!.isUtc, isTrue);
    });

    test('measures actual file size', () async {
      final metadata = await inspectWav();

      expect(metadata.fileSizeBytes, 88244);
    });

    test('calculates Nyquist frequency', () async {
      final metadata = await inspectWav();

      expect(metadata.nyquistFrequency, 22050);
    });
  });

  group('Acquisition metadata preservation', () {
    test('preserves source information', () async {
      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          source: AudioSource.microphone,
        ),
      );

      expect(
        metadata.source,
        AudioSource.microphone,
      );
    });

    test('preserves original filename', () async {
      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          originalFileName: 'original_capture.wav',
        ),
      );

      expect(
        metadata.originalFileName,
        'original_capture.wav',
      );
    });

    test('preserves acquisition timestamp', () async {
      final acquiredAt = DateTime.utc(
        2026,
        12,
        8,
      );

      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          acquiredAt: acquiredAt,
        ),
      );

      expect(metadata.acquiredAt, acquiredAt);
    });

    test('preserves import timestamp', () async {
      final importedAt = DateTime.utc(
        2026,
        12,
        8,
      );

      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          importedAt: importedAt,
        ),
      );

      expect(metadata.importedAt, importedAt);
    });

    test('preserves device information', () async {
      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          deviceName: 'Synthetic test device',
        ),
      );

      expect(
        metadata.deviceName,
        'Synthetic test device',
      );
    });

    test('preserves requested recording settings', () async {
      final requested = <String, Object?>{
        'sampleRate': 44100,
        'numChannels': 1,
        'bitsPerSample': 16,
        'noiseSuppress': false,
      };

      final metadata = await inspectWav(
        sampleRate: 48000,
        numChannels: 2,
        existingMetadata: AudioMetadata(
          requestedSettings: requested,
        ),
      );

      expect(metadata.requestedSettings, requested);
      expect(metadata.sampleRate, 48000);
      expect(metadata.numChannels, 2);
    });

    test('replaces stale technical properties', () async {
      final metadata = await inspectWav(
        existingMetadata: AudioMetadata(
          detectedFormat: AudioFormat.mp3,
          sampleRate: 22050,
          numChannels: 2,
          codec: 'mp3',
        ),
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.wav,
      );

      expect(metadata.sampleRate, 44100);
      expect(metadata.numChannels, 1);
      expect(metadata.codec, 'pcm_s16le');
    });
  });

  group('Content-based format identification', () {
    test('recognizes WAV with incorrect extension', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
        name: 'audio.bin',
      );

      final metadata = await service.inspectFile(
        file.path,
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.wav,
      );
    });

    test('does not trust WAV filename extension', () async {
      final file = await createFile(
        [1, 2, 3, 4],
        name: 'not_really.wav',
      );

      final metadata = await service.inspectFile(
        file.path,
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.unknown,
      );

      expect(metadata.hasBeenInspected, isFalse);
    });

    test('does not invent unsupported audio properties', () async {
      final file = await createFile(
        [1, 2, 3, 4],
        name: 'unknown.bin',
      );

      final metadata = await service.inspectFile(
        file.path,
      );

      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.duration, isNull);
    });

    test('clears stale properties for unsupported files', () async {
      final file = await createFile(
        [1, 2, 3, 4],
      );

      final metadata = await service.inspectFile(
        file.path,
        existingMetadata: AudioMetadata(
          detectedFormat: AudioFormat.wav,
          sampleRate: 44100,
          numChannels: 1,
          inspectedAt: DateTime.utc(2026),
        ),
      );

      expect(
        metadata.detectedFormat,
        AudioFormat.unknown,
      );

      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.inspectedAt, isNull);
    });

    test('rejects malformed RIFF WAVE contents', () async {
      final bytes = WavFixtureBuilder.pcmWav();

      final file = await createFile(
        bytes.sublist(0, 20),
      );

      await expectLater(
        service.inspectFile(file.path),
        throwsFormatException,
      );
    });

    test('rejects unsupported WAV encoding', () async {
      final file = await createFile(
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
      );

      await expectLater(
        service.inspectFile(file.path),
        throwsFormatException,
      );
    });
  });

  group('Inspection integrity', () {
    test('generates the actual file checksum', () async {
      final file = await createFile(
        WavFixtureBuilder.sineWave(),
      );

      final expected = await integrity.calculateFileChecksum(
        file.path,
      );

      final metadata = await service.inspectFile(
        file.path,
      );

      expect(metadata.sha256Checksum, expected);
    });

    test('accepts an existing matching checksum', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      final checksum = await integrity.calculateFileChecksum(
        file.path,
      );

      final metadata = await service.inspectFile(
        file.path,
        existingMetadata: AudioMetadata(
          sha256Checksum: checksum,
        ),
      );

      expect(metadata.sha256Checksum, checksum);
    });

    test('rejects a conflicting checksum', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          existingMetadata: AudioMetadata(
            sha256Checksum: List.filled(64, '0').join(),
          ),
        ),
        throwsStateError,
      );
    });

    test('rejects a conflicting file size', () async {
      final file = await createFile(
        WavFixtureBuilder.pcmWav(),
      );

      await expectLater(
        service.inspectFile(
          file.path,
          existingMetadata: AudioMetadata(
            fileSizeBytes: 1,
          ),
        ),
        throwsStateError,
      );
    });

    test('does not modify original audio bytes', () async {
      final bytes = WavFixtureBuilder.sineWave();

      final file = await createFile(bytes);

      await service.inspectFile(file.path);

      expect(await file.readAsBytes(), bytes);
    });

    test('rejects empty files', () async {
      final file = await createFile([]);

      await expectLater(
        service.inspectFile(file.path),
        throwsFormatException,
      );
    });

    test('rejects missing files', () async {
      await expectLater(
        service.inspectFile(
          '${temporaryDirectory.path}/missing.wav',
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('metadata survives JSON round trip', () async {
      final metadata = await inspectWav();

      final restored = AudioMetadata.fromJson(
        metadata.toJson(),
      );

      expect(
        restored.toJson(),
        metadata.toJson(),
      );
    });
  });
}
