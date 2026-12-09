import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';
import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_integrity_service.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';

import '../../fixtures/audio/wav_fixture_builder.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService pregnancyStorage;
  late RecordingStorageService recordingStorage;

  const integrityService = AudioIntegrityService();

  final recordingDate = DateTime.utc(2026, 12, 8, 12);

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_audio_acquisition_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );

    recordingStorage = RecordingStorageService.forTesting(
      appDirectory: temporaryDirectory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  Future<File> createSource(
    List<int> bytes, {
    String fileName = 'synthetic_audio.wav',
  }) async {
    final file = File(
      '${temporaryDirectory.path}/$fileName',
    );

    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  Future<AudioRecording> saveSource(
    File source, {
    AudioMetadata? metadata,
    Duration duration = const Duration(seconds: 1),
  }) {
    return recordingStorage.saveRecording(
      sourcePath: source.path,
      createdAt: recordingDate,
      duration: duration,
      name: 'Synthetic acquisition test',
      audioMetadata: metadata ??
          AudioMetadata(
            source: AudioSource.synthetic,
            acquiredAt: recordingDate,
          ),
    );
  }

  group('Automatic audio acquisition inspection', () {
    test('automatically detects valid PCM WAV audio', () async {
      final source = await createSource(
        WavFixtureBuilder.sineWave(),
      );

      final recording = await saveSource(source);
      final metadata = recording.audioMetadata!;

      expect(metadata.detectedFormat, AudioFormat.wav);
      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.inspected,
      );
      expect(metadata.hasSuccessfulInspection, isTrue);
      expect(metadata.inspectedAt, isNotNull);
      expect(metadata.inspectionAttemptedAt, isNotNull);
      expect(metadata.inspectionMessage, isNull);
      expect(metadata.source, AudioSource.synthetic);
    });

    test('automatically extracts measured audio properties', () async {
      final source = await createSource(
        WavFixtureBuilder.pcmWav(
          sampleRate: 48000,
          numChannels: 2,
          bitsPerSample: 24,
          frameCount: 48000,
        ),
      );

      final recording = await saveSource(source);
      final metadata = recording.audioMetadata!;

      expect(metadata.sampleRate, 48000);
      expect(metadata.numChannels, 2);
      expect(metadata.bitsPerSample, 24);
      expect(metadata.codec, 'pcm_s24le');
      expect(metadata.bitRate, 2304000);
      expect(metadata.isStereo, isTrue);
      expect(metadata.nyquistFrequency, 24000);
    });

    test('measures duration independently of supplied duration', () async {
      final source = await createSource(
        WavFixtureBuilder.sineWave(
          duration: const Duration(milliseconds: 1500),
        ),
      );

      final recording = await saveSource(
        source,
        duration: const Duration(seconds: 10),
      );

      expect(
        recording.audioMetadata!.duration,
        const Duration(milliseconds: 1500),
      );

      expect(
        recording.duration,
        const Duration(seconds: 10),
      );
    });

    test('keeps requested settings separate from measured properties',
        () async {
      final source = await createSource(
        WavFixtureBuilder.pcmWav(
          sampleRate: 48000,
          numChannels: 2,
          bitsPerSample: 24,
          frameCount: 48000,
        ),
      );

      final requestedSettings = AudioCaptureConfig.research.toJson();

      final recording = await saveSource(
        source,
        metadata: AudioMetadata(
          source: AudioSource.synthetic,
          requestedSettings: requestedSettings,
        ),
      );

      final metadata = recording.audioMetadata!;

      expect(metadata.requestedSettings, requestedSettings);

      expect(metadata.requestedSettings!['sampleRate'], 44100);
      expect(metadata.requestedSettings!['numChannels'], 1);
      expect(metadata.requestedSettings!['bitsPerSample'], 16);

      expect(metadata.sampleRate, 48000);
      expect(metadata.numChannels, 2);
      expect(metadata.bitsPerSample, 24);
    });
  });

  group('Original audio and integrity preservation', () {
    test('preserves every original PCM WAV byte', () async {
      final originalBytes = WavFixtureBuilder.sineWave(
        frequency: 220,
        amplitude: 0.7,
      );

      final source = await createSource(originalBytes);
      final recording = await saveSource(source);

      final storedPath = await recordingStorage.getRecordingPath(recording);

      expect(
        await File(storedPath).readAsBytes(),
        orderedEquals(originalBytes),
      );

      expect(
        await source.readAsBytes(),
        orderedEquals(originalBytes),
      );

      expect(
        recording.audioMetadata!.fileSizeBytes,
        originalBytes.length,
      );
    });

    test('automatically calculates and verifies SHA-256 integrity', () async {
      final originalBytes = WavFixtureBuilder.sineWave();
      final source = await createSource(originalBytes);

      final expectedChecksum =
          integrityService.calculateBytesChecksum(originalBytes);

      final recording = await saveSource(source);

      expect(
        recording.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('detects WAV content independently of file extension', () async {
      final source = await createSource(
        WavFixtureBuilder.sineWave(),
        fileName: 'incorrect_extension.mp3',
      );

      final recording = await saveSource(source);

      expect(recording.fileName.endsWith('.mp3'), isTrue);
      expect(
        recording.audioMetadata!.detectedFormat,
        AudioFormat.wav,
      );
      expect(
        recording.audioMetadata!.inspectionStatus,
        AudioInspectionStatus.inspected,
      );
    });
  });

  group('Non-destructive acquisition limitations', () {
    test('preserves unsupported audio without inventing properties', () async {
      final originalBytes = <int>[
        10,
        20,
        30,
        40,
        50,
        60,
        70,
        80,
      ];

      final source = await createSource(
        originalBytes,
        fileName: 'unsupported.mp3',
      );

      final recording = await saveSource(source);
      final metadata = recording.audioMetadata!;

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.unsupportedFormat,
      );

      expect(metadata.detectedFormat, AudioFormat.unknown);
      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.duration, isNull);
      expect(metadata.inspectedAt, isNull);
      expect(metadata.hasInspectionMessage, isTrue);

      final storedPath = await recordingStorage.getRecordingPath(recording);

      expect(
        await File(storedPath).readAsBytes(),
        orderedEquals(originalBytes),
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('preserves malformed WAV files with invalid audio status', () async {
      final originalBytes = WavFixtureBuilder.sineWave().sublist(0, 20);

      final source = await createSource(originalBytes);
      final recording = await saveSource(source);

      final metadata = recording.audioMetadata!;

      expect(metadata.detectedFormat, AudioFormat.wav);

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.invalidAudio,
      );

      expect(metadata.hasSuccessfulInspection, isFalse);
      expect(metadata.hasInspectionMessage, isTrue);
      expect(metadata.sampleRate, isNull);
      expect(metadata.inspectedAt, isNull);

      final storedPath = await recordingStorage.getRecordingPath(recording);

      expect(
        await File(storedPath).readAsBytes(),
        orderedEquals(originalBytes),
      );
    });
  });

  group('Acquisition metadata persistence and protection', () {
    test('preserves measured metadata after restarting storage', () async {
      final source = await createSource(
        WavFixtureBuilder.sineWave(),
      );

      final original = await saveSource(source);

      final restartedPregnancyStorage = PregnancyStorageService.forTesting(
        temporaryDirectory,
      );

      await restartedPregnancyStorage.loadPregnancies();

      final restartedStorage = RecordingStorageService.forTesting(
        appDirectory: temporaryDirectory,
        pregnancyStorage: restartedPregnancyStorage,
      );

      final restored = await restartedStorage.getRecordingById(
        original.id,
      );

      expect(restored.toJson(), original.toJson());

      expect(
        restored.audioMetadata!.hasSuccessfulInspection,
        isTrue,
      );

      expect(
        await restartedStorage.verifyRecordingIntegrity(
          original.id,
        ),
        isTrue,
      );
    });

    test('personal edits and associations preserve measured metadata',
        () async {
      final originalBytes = WavFixtureBuilder.sineWave();
      final source = await createSource(originalBytes);

      final original = await saveSource(source);

      final originalMetadata = original.audioMetadata!.toJson();

      await recordingStorage.updateRecording(
        original.copyWith(
          name: 'Updated personal recording',
          notes: 'Updated personal notes',
          isFavorite: true,
        ),
      );

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      final assigned = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(assigned.pregnancyId, pregnancy.id);
      expect(assigned.audioMetadata!.toJson(), originalMetadata);

      await recordingStorage.unassignRecording(original.id);

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.isUnassigned, isTrue);
      expect(restored.name, 'Updated personal recording');
      expect(restored.notes, 'Updated personal notes');
      expect(restored.isFavorite, isTrue);

      expect(
        restored.audioMetadata!.toJson(),
        originalMetadata,
      );

      final storedPath = await recordingStorage.getRecordingPath(restored);

      expect(
        await File(storedPath).readAsBytes(),
        orderedEquals(originalBytes),
      );
    });

    test('rejects incorrect checksums without saving a recording', () async {
      final originalBytes = WavFixtureBuilder.sineWave();
      final source = await createSource(originalBytes);

      final incorrectChecksum =
          integrityService.calculateBytesChecksum([1, 2, 3]);

      await expectLater(
        saveSource(
          source,
          metadata: AudioMetadata(
            source: AudioSource.synthetic,
            sha256Checksum: incorrectChecksum,
          ),
        ),
        throwsStateError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );

      final storageDirectory = Directory(
        '${temporaryDirectory.path}/soundscope_recordings',
      );

      if (await storageDirectory.exists()) {
        expect(
          await storageDirectory.list().toList(),
          isEmpty,
        );
      }

      expect(
        await source.readAsBytes(),
        orderedEquals(originalBytes),
      );
    });
  });
}
