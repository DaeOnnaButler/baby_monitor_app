import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late File sourceFile;

  late PregnancyStorageService pregnancyStorage;
  late RecordingStorageService recordingStorage;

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

  final recordingDate = DateTime.utc(
    2026,
    12,
    7,
    10,
    30,
  );

  Future<AudioRecording> saveTestRecording({
    String name = 'Test recording',
    String? pregnancyId,
    List<String> babyIds = const [],
    DateTime? createdAt,
  }) {
    return recordingStorage.saveRecording(
      sourcePath: sourceFile.path,
      createdAt: createdAt ?? recordingDate,
      duration: const Duration(seconds: 30),
      name: name,
      notes: 'Original test notes',
      isFavorite: true,
      pregnancyId: pregnancyId,
      babyIds: babyIds,
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_audio_test_',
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
      '${temporaryDirectory.path}/source.m4a',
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

  group('RecordingStorageService', () {
    // TEST 1
    test('Saves and loads an unassigned recording', () async {
      final saved = await saveTestRecording();

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 1);
      expect(recordings.single.id, saved.id);
      expect(recordings.single.name, 'Test recording');
      expect(recordings.single.isUnassigned, isTrue);
      expect(recordings.single.babyIds, isEmpty);

      final path = await recordingStorage.getRecordingPath(
        saved,
      );

      expect(await File(path).exists(), isTrue);
      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    // TEST 2
    test('Saves a recording with a pregnancy', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        name: 'Test pregnancy',
        expectedBabyCount: 1,
      );

      final saved = await saveTestRecording(
        pregnancyId: pregnancy.id,
      );

      final restored = await recordingStorage.getRecordingById(
        saved.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expect(restored.hasPregnancy, isTrue);
      expect(restored.babyIds, isEmpty);
    });

    // TEST 3
    test('Saves multiple baby associations', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        name: 'Twin pregnancy',
        expectedBabyCount: 2,
      );

      final babyIds = pregnancy.babies.map((baby) => baby.id).toList();

      final saved = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: babyIds,
      );

      final restored = await recordingStorage.getRecordingById(
        saved.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expect(restored.babyIds, babyIds);
      expect(restored.hasBabyAssociations, isTrue);
    });

    // TEST 4
    test('Loads legacy recording metadata', () async {
      final directory = Directory(
        '${temporaryDirectory.path}/soundscope_recordings',
      );

      await directory.create(recursive: true);

      final legacyAudio = File(
        '${directory.path}/legacy-001.m4a',
      );

      await legacyAudio.writeAsBytes(
        originalBytes,
      );

      final legacyMetadata = File(
        '${directory.path}/legacy-001.json',
      );

      final legacyJson = {
        'id': 'legacy-001',
        'name': 'Legacy recording',
        'fileName': 'legacy-001.m4a',
        'createdAt': recordingDate.toIso8601String(),
        'durationMilliseconds': 30000,
        'notes': 'Previous notes',
        'isFavorite': true,
      };

      await legacyMetadata.writeAsString(
        jsonEncode(legacyJson),
      );

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 1);

      final recording = recordings.single;

      expect(recording.id, 'legacy-001');
      expect(recording.name, 'Legacy recording');
      expect(recording.notes, 'Previous notes');
      expect(recording.isFavorite, isTrue);
      expect(recording.isUnassigned, isTrue);
      expect(recording.babyIds, isEmpty);

      expect(
        await legacyAudio.readAsBytes(),
        originalBytes,
      );

      expect(
        jsonDecode(
          await legacyMetadata.readAsString(),
        ),
        legacyJson,
      );
    });

    // TEST 5
    test('Rejects a nonexistent pregnancy', () async {
      await expectLater(
        saveTestRecording(
          pregnancyId: 'missing-pregnancy',
        ),
        throwsStateError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    // TEST 6
    test('Rejects babies without a pregnancy', () async {
      await expectLater(
        saveTestRecording(
          babyIds: ['baby-001'],
        ),
        throwsArgumentError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    // TEST 7
    test('Rejects a nonexistent baby', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      await expectLater(
        saveTestRecording(
          pregnancyId: pregnancy.id,
          babyIds: ['missing-baby'],
        ),
        throwsArgumentError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    // TEST 8
    test('Rejects babies from another pregnancy', () async {
      final first = await pregnancyStorage.createPregnancy(
        name: 'First pregnancy',
        expectedBabyCount: 1,
      );

      final second = await pregnancyStorage.createPregnancy(
        name: 'Second pregnancy',
        expectedBabyCount: 1,
        archiveCurrentPregnancy: true,
      );

      await expectLater(
        saveTestRecording(
          pregnancyId: second.id,
          babyIds: [first.babies.single.id],
        ),
        throwsArgumentError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    // TEST 9
    test('Filters recordings by pregnancy', () async {
      final first = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final firstRecording = await saveTestRecording(
        pregnancyId: first.id,
      );

      final second = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
        archiveCurrentPregnancy: true,
      );

      final secondRecording = await saveTestRecording(
        pregnancyId: second.id,
      );

      await saveTestRecording();

      final firstResults = await recordingStorage.getRecordingsForPregnancy(
        first.id,
      );

      final secondResults = await recordingStorage.getRecordingsForPregnancy(
        second.id,
      );

      expect(firstResults.length, 1);
      expect(
        firstResults.single.id,
        firstRecording.id,
      );

      expect(secondResults.length, 1);
      expect(
        secondResults.single.id,
        secondRecording.id,
      );
    });

    // TEST 10
    test('Filters recordings by baby', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final babyA = pregnancy.babies[0].id;
      final babyB = pregnancy.babies[1].id;

      final first = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: [babyA],
      );

      final second = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: [babyB],
      );

      final shared = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: [babyA, babyB],
      );

      final resultsA = await recordingStorage.getRecordingsForBaby(
        babyA,
      );

      final resultsB = await recordingStorage.getRecordingsForBaby(
        babyB,
      );

      expect(
        resultsA.map((item) => item.id),
        unorderedEquals([first.id, shared.id]),
      );

      expect(
        resultsB.map((item) => item.id),
        unorderedEquals([second.id, shared.id]),
      );
    });

    // TEST 11
    test('Filters unassigned recordings', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final unassigned = await saveTestRecording();

      await saveTestRecording(
        pregnancyId: pregnancy.id,
      );

      final results = await recordingStorage.getUnassignedRecordings();

      expect(results.length, 1);
      expect(results.single.id, unassigned.id);
    });

    // TEST 12
    test('Assigns and reassigns an existing recording', () async {
      final original = await saveTestRecording();

      final first = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final assigned = await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: first.id,
        babyIds: [first.babies.single.id],
      );

      expect(assigned.pregnancyId, first.id);
      expect(
        assigned.babyIds,
        [first.babies.single.id],
      );

      final second = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
        archiveCurrentPregnancy: true,
      );

      final reassigned = await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: second.id,
        babyIds: [second.babies[0].id],
      );

      expect(reassigned.id, original.id);
      expect(reassigned.fileName, original.fileName);
      expect(reassigned.createdAt, original.createdAt);
      expect(reassigned.duration, original.duration);
      expect(reassigned.pregnancyId, second.id);
      expect(
        reassigned.babyIds,
        [second.babies[0].id],
      );

      expect(
        await recordingStorage.getRecordingsForPregnancy(
          first.id,
        ),
        isEmpty,
      );

      expect(
        (await recordingStorage.getRecordings()).length,
        1,
      );
    });

    // TEST 13
    test('Unassigns a recording without deleting it', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      final updated = await recordingStorage.unassignRecording(
        original.id,
      );

      expect(updated.isUnassigned, isTrue);
      expect(updated.babyIds, isEmpty);
      expect(updated.id, original.id);
      expect(updated.fileName, original.fileName);

      final path = await recordingStorage.getRecordingPath(
        updated,
      );

      expect(await File(path).exists(), isTrue);
      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    // TEST 14
    test('Metadata updates preserve pregnancy associations', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveTestRecording();

      await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      // Intentionally use an older recording snapshot.
      await recordingStorage.updateRecording(
        original.copyWith(
          name: 'Renamed recording',
          notes: 'Updated notes',
          isFavorite: false,
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Renamed recording');
      expect(restored.notes, 'Updated notes');
      expect(restored.isFavorite, isFalse);

      expect(restored.pregnancyId, pregnancy.id);
      expect(
        restored.babyIds,
        [pregnancy.babies.single.id],
      );

      expect(restored.id, original.id);
      expect(restored.fileName, original.fileName);
    });

    // TEST 15
    test('Association changes preserve original audio bytes', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final original = await saveTestRecording();

      final path = await recordingStorage.getRecordingPath(
        original,
      );

      final audioFile = File(path);

      final bytesBefore = await audioFile.readAsBytes();

      await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: pregnancy.babies.map((baby) => baby.id).toList(),
      );

      // A rejected reassignment must not change
      // the existing association or audio file.
      await expectLater(
        recordingStorage.assignRecording(
          recordingId: original.id,
          pregnancyId: pregnancy.id,
          babyIds: ['invalid-baby'],
        ),
        throwsArgumentError,
      );

      final stillAssigned = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(
        stillAssigned.pregnancyId,
        pregnancy.id,
      );

      expect(stillAssigned.babyIds.length, 2);

      await recordingStorage.unassignRecording(
        original.id,
      );

      expect(
        await audioFile.readAsBytes(),
        bytesBefore,
      );

      expect(
        await sourceFile.readAsBytes(),
        originalBytes,
      );
    });

    // TEST 16
    test('Preserves recordings throughout pregnancy lifecycle', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      await pregnancyStorage.pausePregnancy(
        pregnancy.id,
      );

      await pregnancyStorage.resumePregnancy(
        pregnancy.id,
      );

      await pregnancyStorage.archivePregnancy(
        pregnancy.id,
      );

      final archivedRecordings =
          await recordingStorage.getRecordingsForPregnancy(
        pregnancy.id,
      );

      expect(archivedRecordings.single.id, original.id);

      await pregnancyStorage.restorePregnancy(
        pregnancy.id,
      );

      await pregnancyStorage.completePregnancy(
        pregnancy.id,
      );

      final completedRecordings =
          await recordingStorage.getRecordingsForPregnancy(
        pregnancy.id,
      );

      expect(
        completedRecordings.single.id,
        original.id,
      );

      await pregnancyStorage.restorePregnancy(
        pregnancy.id,
        reopenCompletedPregnancy: true,
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expect(restored.babyIds, original.babyIds);

      final path = await recordingStorage.getRecordingPath(
        restored,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    // TEST 17
    test('Associations persist after restarting storage', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final original = await saveTestRecording(
        pregnancyId: pregnancy.id,
        babyIds: pregnancy.babies.map((baby) => baby.id).toList(),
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

      expect(
        restored.toJson(),
        original.toJson(),
      );

      final results = await restartedRecordingStorage.getRecordingsForPregnancy(
        pregnancy.id,
      );

      expect(results.length, 1);
      expect(results.single.id, original.id);
    });

    // TEST 18
    test('Deleting one recording preserves other recordings', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final first = await saveTestRecording(
        name: 'Delete this recording',
        pregnancyId: pregnancy.id,
      );

      final second = await saveTestRecording(
        name: 'Keep this recording',
        pregnancyId: pregnancy.id,
      );

      final firstPath = await recordingStorage.getRecordingPath(
        first,
      );

      final secondPath = await recordingStorage.getRecordingPath(
        second,
      );

      await recordingStorage.deleteRecording(
        first,
      );

      expect(await File(firstPath).exists(), isFalse);
      expect(await File(secondPath).exists(), isTrue);

      final remaining = await recordingStorage.getRecordings();

      expect(remaining.length, 1);
      expect(remaining.single.id, second.id);

      expect(
        pregnancyStorage.getPregnancyById(
          pregnancy.id,
        ),
        isNotNull,
      );

      expect(
        await File(secondPath).readAsBytes(),
        originalBytes,
      );
    });
  });
}
