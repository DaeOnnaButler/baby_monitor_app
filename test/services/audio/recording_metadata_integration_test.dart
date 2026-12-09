import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';
import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late File sourceFile;

  late PregnancyStorageService pregnancyStorage;
  late RecordingStorageService recordingStorage;

  final recordingDate = DateTime.utc(2026, 12, 8, 12);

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

  Map<String, dynamic> expectedVerifiedMetadata(
    AudioMetadata metadata,
  ) {
    return {
      ...metadata.toJson(),
      'inspectionStatus': 'unsupportedFormat',
      'inspectionAttemptedAt': isA<String>(),
      'inspectionMessage':
          'Technical inspection is not supported for this file format.',
      'inspectedAt': null,
      'fileSizeBytes': originalBytes.length,
      'sha256Checksum': '73f1171adc7e49b09423da2515a1077e3'
          'cc63e3fabcb9846cac437d044ac57ec',
    };
  }

  AudioMetadata createMetadata() {
    return AudioMetadata(
      source: AudioSource.synthetic,
      originalFileName: 'synthetic_test.m4a',
      fileSizeBytes: originalBytes.length,
      acquiredAt: recordingDate,
      requestedSettings: AudioCaptureConfig.research.toJson(),
    );
  }

  Future<AudioRecording> saveRecording({
    AudioMetadata? metadata,
    String? pregnancyId,
    List<String> babyIds = const [],
  }) {
    return recordingStorage.saveRecording(
      sourcePath: sourceFile.path,
      createdAt: recordingDate,
      duration: const Duration(seconds: 30),
      name: 'Synthetic test recording',
      notes: 'Original notes',
      isFavorite: true,
      pregnancyId: pregnancyId,
      babyIds: babyIds,
      audioMetadata: metadata,
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_metadata_integration_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );

    recordingStorage = RecordingStorageService.forTesting(
      appDirectory: temporaryDirectory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();

    sourceFile = File(
      '${temporaryDirectory.path}/synthetic_test.m4a',
    );

    await sourceFile.writeAsBytes(
      originalBytes,
      flush: true,
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('AudioRecording metadata integration', () {
    test('generates integrity metadata when none is supplied', () async {
      final recording = await saveRecording();

      expect(recording.audioMetadata, isNotNull);
      expect(recording.hasAudioMetadata, isTrue);
      expect(
        recording.audioMetadata!.toJson(),
        expectedVerifiedMetadata(AudioMetadata()),
      );
    });

    test('supports recordings with technical metadata', () async {
      final metadata = createMetadata();

      final recording = await saveRecording(
        metadata: metadata,
      );

      expect(recording.hasAudioMetadata, isTrue);
      expect(
        recording.audioMetadata!.toJson(),
        expectedVerifiedMetadata(metadata),
      );
    });

    test('serializes technical metadata into recording JSON', () async {
      final metadata = createMetadata();

      final recording = await saveRecording(
        metadata: metadata,
      );

      final json = recording.toJson();

      expect(
        json['audioMetadata'],
        expectedVerifiedMetadata(metadata),
      );
    });

    test('includes automatic integrity metadata in recording JSON', () async {
      final recording = await saveRecording();

      expect(
        recording.toJson().containsKey('audioMetadata'),
        isTrue,
      );
    });

    test('preserves metadata through JSON round trip', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final restored = AudioRecording.fromJson(
        jsonDecode(
          jsonEncode(original.toJson()),
        ) as Map<String, dynamic>,
      );

      expect(
        restored.toJson(),
        original.toJson(),
      );
    });

    test('loads legacy JSON without technical metadata', () {
      final recording = AudioRecording.fromJson({
        'id': 'legacy-test',
        'name': 'Legacy recording',
        'fileName': 'legacy-test.m4a',
        'createdAt': recordingDate.toIso8601String(),
        'durationMilliseconds': 30000,
      });

      expect(recording.hasAudioMetadata, isFalse);
      expect(recording.audioMetadata, isNull);
      expect(recording.name, 'Legacy recording');
      expect(recording.duration.inSeconds, 30);
    });

    test('loads JSON with explicitly null metadata', () {
      final recording = AudioRecording.fromJson({
        'id': 'legacy-test',
        'name': 'Legacy recording',
        'fileName': 'legacy-test.m4a',
        'createdAt': recordingDate.toIso8601String(),
        'durationMilliseconds': 30000,
        'audioMetadata': null,
      });

      expect(recording.audioMetadata, isNull);
      expect(recording.hasAudioMetadata, isFalse);
    });

    test('copyWith preserves technical metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final updated = original.copyWith(
        name: 'Updated recording',
        notes: 'Updated notes',
        isFavorite: false,
      );

      expect(
        updated.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );

      expect(updated.id, original.id);
      expect(updated.fileName, original.fileName);
      expect(updated.name, 'Updated recording');
      expect(updated.notes, 'Updated notes');
      expect(updated.isFavorite, isFalse);
    });
  });

  group('Technical metadata persistence', () {
    test('saves metadata to persistent storage', () async {
      final metadata = createMetadata();

      final recording = await saveRecording(
        metadata: metadata,
      );

      final metadataFile = File(
        '${temporaryDirectory.path}/'
        'soundscope_recordings/${recording.id}.json',
      );

      final json = jsonDecode(
        await metadataFile.readAsString(),
      ) as Map<String, dynamic>;

      expect(
        json['audioMetadata'],
        expectedVerifiedMetadata(metadata),
      );
    });

    test('restores metadata when loading a recording by ID', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(
        restored.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('restores metadata when loading all recordings', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 1);

      expect(
        recordings.single.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('preserves metadata after restarting storage', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final restartedPregnancyStorage = PregnancyStorageService.forTesting(
        temporaryDirectory,
      );

      await restartedPregnancyStorage.loadPregnancies();

      final restartedRecordingStorage = RecordingStorageService.forTesting(
        appDirectory: temporaryDirectory,
        pregnancyStorage: restartedPregnancyStorage,
      );

      final restored = await restartedRecordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.toJson(), original.toJson());
    });

    test('supports recordings with and without supplied metadata', () async {
      final legacy = await saveRecording();

      final modern = await saveRecording(
        metadata: createMetadata(),
      );

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 2);

      final restoredLegacy = recordings.firstWhere(
        (recording) => recording.id == legacy.id,
      );

      final restoredModern = recordings.firstWhere(
        (recording) => recording.id == modern.id,
      );

      expect(restoredLegacy.hasAudioMetadata, isTrue);
      expect(
        restoredLegacy.audioMetadata!.toJson(),
        expectedVerifiedMetadata(AudioMetadata()),
      );
      expect(restoredModern.hasAudioMetadata, isTrue);
    });

    test('does not infer measured properties from requested settings',
        () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      final metadata = restored.audioMetadata!;

      expect(metadata.hasRequestedSettings, isTrue);
      expect(metadata.sampleRate, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.numChannels, isNull);
      expect(
        metadata.detectedFormat,
        AudioFormat.unknown,
      );
    });
  });

  group('Metadata protection during recording updates', () {
    test('renaming preserves technical metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      await recordingStorage.updateRecording(
        original.copyWith(
          name: 'Renamed recording',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Renamed recording');

      expect(
        restored.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('editing notes preserves technical metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      await recordingStorage.updateRecording(
        original.copyWith(
          notes: 'New personal notes',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.notes, 'New personal notes');

      expect(
        restored.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('changing favorites preserves technical metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      await recordingStorage.updateRecording(
        original.copyWith(isFavorite: false),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.isFavorite, isFalse);

      expect(
        restored.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('ordinary updates cannot replace technical metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final replacement = AudioRecording(
        id: original.id,
        name: 'Updated name',
        fileName: original.fileName,
        createdAt: original.createdAt,
        duration: original.duration,
        audioMetadata: AudioMetadata(
          sampleRate: 48000,
        ),
      );

      await recordingStorage.updateRecording(
        replacement,
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Updated name');

      expect(
        restored.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('ordinary updates preserve original audio bytes', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      await recordingStorage.updateRecording(
        original.copyWith(
          name: 'Updated recording',
          notes: 'Updated notes',
          isFavorite: false,
        ),
      );

      final path = await recordingStorage.getRecordingPath(
        original,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });
  });

  group('Pregnancy association metadata protection', () {
    test('saving with baby associations preserves metadata', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final babyIds = pregnancy.babies.map((baby) => baby.id).toList();

      final metadata = createMetadata();

      final original = await saveRecording(
        metadata: metadata,
        pregnancyId: pregnancy.id,
        babyIds: babyIds,
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expect(restored.babyIds, babyIds);

      expect(
        restored.audioMetadata!.toJson(),
        expectedVerifiedMetadata(metadata),
      );
    });

    test('assigning a pregnancy preserves metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final assigned = await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      expect(assigned.pregnancyId, pregnancy.id);

      expect(
        assigned.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('reassigning a pregnancy preserves metadata', () async {
      final first = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveRecording(
        metadata: createMetadata(),
        pregnancyId: first.id,
        babyIds: [first.babies.single.id],
      );

      final second = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
        archiveCurrentPregnancy: true,
      );

      final reassigned = await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: second.id,
        babyIds: [second.babies.single.id],
      );

      expect(reassigned.pregnancyId, second.id);

      expect(
        reassigned.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('unassigning a pregnancy preserves metadata', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveRecording(
        metadata: createMetadata(),
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      final unassigned = await recordingStorage.unassignRecording(
        original.id,
      );

      expect(unassigned.isUnassigned, isTrue);
      expect(unassigned.babyIds, isEmpty);

      expect(
        unassigned.audioMetadata!.toJson(),
        original.audioMetadata!.toJson(),
      );
    });

    test('rejected association changes preserve metadata', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      await expectLater(
        recordingStorage.assignRecording(
          recordingId: original.id,
          pregnancyId: 'missing-pregnancy',
        ),
        throwsStateError,
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.toJson(), original.toJson());
    });

    test('association changes preserve original audio bytes', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      await recordingStorage.unassignRecording(
        original.id,
      );

      final path = await recordingStorage.getRecordingPath(
        original,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );

      expect(
        await sourceFile.readAsBytes(),
        originalBytes,
      );
    });
  });

  group('Recording deletion and metadata isolation', () {
    test('deleting a recording removes its metadata file', () async {
      final original = await saveRecording(
        metadata: createMetadata(),
      );

      final metadataFile = File(
        '${temporaryDirectory.path}/'
        'soundscope_recordings/${original.id}.json',
      );

      final audioPath = await recordingStorage.getRecordingPath(
        original,
      );

      expect(await metadataFile.exists(), isTrue);

      await recordingStorage.deleteRecording(
        original,
      );

      expect(await metadataFile.exists(), isFalse);
      expect(await File(audioPath).exists(), isFalse);
    });

    test('deletion preserves metadata of other recordings', () async {
      final first = await saveRecording(
        metadata: createMetadata(),
      );

      final second = await saveRecording(
        metadata: AudioMetadata(
          source: AudioSource.synthetic,
          originalFileName: 'second_test.m4a',
        ),
      );

      await recordingStorage.deleteRecording(first);

      final restored = await recordingStorage.getRecordingById(
        second.id,
      );

      expect(
        restored.audioMetadata!.toJson(),
        second.audioMetadata!.toJson(),
      );

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 1);
      expect(recordings.single.id, second.id);
    });
  });
}
