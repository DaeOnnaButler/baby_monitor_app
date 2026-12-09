import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_capture_end_reason.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';

import '../../fixtures/audio/wav_fixture_builder.dart';

void main() {
  late Directory directory;
  late PregnancyStorageService pregnancyStorage;
  late RecordingStorageService storage;
  late File sourceFile;

  final acquiredAt = DateTime.utc(2026, 12, 8, 10);
  final interruptedAt = DateTime.utc(2026, 12, 8, 10, 1);
  final endedAt = DateTime.utc(2026, 12, 8, 10, 1, 2);

  AudioMetadata createMetadata() {
    return AudioMetadata(
      source: AudioSource.microphone,
      originalFileName: 'capture.wav',
      acquiredAt: acquiredAt,
      captureEndReason: AudioCaptureEndReason.recorderPaused,
      captureEndedAt: endedAt,
      interruptionDetectedAt: interruptedAt,
      wasRecovered: true,
      captureWarning: 'Recording was interrupted.',
      requestedSettings: AudioCaptureConfig.research.toJson(),
    );
  }

  Future<AudioRecording> saveRecording({
    String? pregnancyId,
    List<String> babyIds = const [],
  }) {
    return storage.saveRecording(
      sourcePath: sourceFile.path,
      createdAt: acquiredAt,
      duration: const Duration(seconds: 3),
      name: 'Original recording',
      notes: 'Original notes',
      isFavorite: false,
      pregnancyId: pregnancyId,
      babyIds: babyIds,
      audioMetadata: createMetadata(),
    );
  }

  void expectProtectedMetadata(
    AudioRecording original,
    AudioRecording updated,
  ) {
    expect(
      updated.audioMetadata?.toJson(),
      original.audioMetadata?.toJson(),
    );

    expect(updated.id, original.id);
    expect(updated.fileName, original.fileName);
    expect(updated.createdAt, original.createdAt);
    expect(updated.duration, original.duration);
    expect(updated.effectiveDuration, original.effectiveDuration);

    final metadata = updated.audioMetadata!;

    expect(metadata.wasInterrupted, isTrue);
    expect(metadata.wasRecovered, isTrue);
    expect(metadata.requiresCaptureReview, isTrue);
    expect(metadata.hasSuccessfulInspection, isTrue);
    expect(metadata.hasIntegrityChecksum, isTrue);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'soundscope_capture_protection_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      directory,
    );

    storage = RecordingStorageService.forTesting(
      appDirectory: directory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();

    sourceFile = File('${directory.path}/capture.wav');

    await sourceFile.writeAsBytes(
      WavFixtureBuilder.pcmWav(),
      flush: true,
    );
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  group('Capture metadata protection during personal edits', () {
    test('Renaming preserves acquisition metadata', () async {
      final original = await saveRecording();

      await storage.updateRecording(
        original.copyWith(name: 'Renamed memory'),
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Renamed memory');
      expectProtectedMetadata(original, restored);
    });

    test('Editing notes preserves acquisition metadata', () async {
      final original = await saveRecording();

      await storage.updateRecording(
        original.copyWith(notes: 'Updated personal notes'),
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.notes, 'Updated personal notes');
      expectProtectedMetadata(original, restored);
    });

    test('Favoriting preserves acquisition metadata', () async {
      final original = await saveRecording();

      await storage.updateRecording(
        original.copyWith(isFavorite: true),
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.isFavorite, isTrue);
      expectProtectedMetadata(original, restored);
    });

    test('Unfavoriting preserves acquisition metadata', () async {
      final original = await saveRecording();

      await storage.updateRecording(
        original.copyWith(isFavorite: true),
      );

      final favorited = await storage.getRecordingById(
        original.id,
      );

      await storage.updateRecording(
        favorited.copyWith(isFavorite: false),
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.isFavorite, isFalse);
      expectProtectedMetadata(original, restored);
    });

    test('Personal edits cannot overwrite capture outcomes', () async {
      final original = await saveRecording();

      final replacement = AudioRecording(
        id: original.id,
        name: 'Updated recording',
        fileName: original.fileName,
        createdAt: original.createdAt,
        duration: original.duration,
        audioMetadata: AudioMetadata(
          captureEndReason: AudioCaptureEndReason.userStopped,
          wasRecovered: false,
        ),
      );

      await storage.updateRecording(replacement);

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Updated recording');
      expectProtectedMetadata(original, restored);
    });

    test('Personal edits cannot erase acquisition metadata', () async {
      final original = await saveRecording();

      final replacement = AudioRecording(
        id: original.id,
        name: 'Updated recording',
        fileName: original.fileName,
        createdAt: original.createdAt,
        duration: original.duration,
      );

      await storage.updateRecording(replacement);

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Updated recording');
      expectProtectedMetadata(original, restored);
    });
  });

  group('Capture metadata protection during associations', () {
    test('Assigning a pregnancy preserves metadata', () async {
      final original = await saveRecording();

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      await storage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expectProtectedMetadata(original, restored);
    });

    test('Assigning multiple babies preserves metadata', () async {
      final original = await saveRecording();

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final babyIds = pregnancy.babies.map((baby) => baby.id).toList();

      await storage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: babyIds,
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.pregnancyId, pregnancy.id);
      expect(restored.babyIds, babyIds);
      expectProtectedMetadata(original, restored);
    });

    test('Reassigning a pregnancy preserves metadata', () async {
      final first = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveRecording(
        pregnancyId: first.id,
        babyIds: [first.babies.single.id],
      );

      final second = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
        archiveCurrentPregnancy: true,
      );

      await storage.assignRecording(
        recordingId: original.id,
        pregnancyId: second.id,
        babyIds: [second.babies.single.id],
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.pregnancyId, second.id);
      expect(restored.babyIds, [second.babies.single.id]);
      expectProtectedMetadata(original, restored);
    });

    test('Removing associations preserves metadata', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final original = await saveRecording(
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      await storage.unassignRecording(original.id);

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.isUnassigned, isTrue);
      expect(restored.babyIds, isEmpty);
      expectProtectedMetadata(original, restored);
    });

    test('Rejected associations preserve the entire recording', () async {
      final original = await saveRecording();

      await expectLater(
        storage.assignRecording(
          recordingId: original.id,
          pregnancyId: 'nonexistent-pregnancy',
        ),
        throwsStateError,
      );

      final restored = await storage.getRecordingById(
        original.id,
      );

      expect(restored.toJson(), original.toJson());
      expectProtectedMetadata(original, restored);
    });
  });

  group('Original audio protection', () {
    test('Combined edits preserve metadata and original bytes', () async {
      final original = await saveRecording();
      final originalBytes = await sourceFile.readAsBytes();

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 2,
      );

      final assigned = await storage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: pregnancy.babies.map((baby) => baby.id).toList(),
      );

      await storage.updateRecording(
        assigned.copyWith(
          name: 'Updated memory',
          notes: 'Updated notes',
          isFavorite: true,
        ),
      );

      await storage.unassignRecording(original.id);

      final restartedStorage = RecordingStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final restored = await restartedStorage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Updated memory');
      expect(restored.notes, 'Updated notes');
      expect(restored.isFavorite, isTrue);
      expect(restored.isUnassigned, isTrue);

      expectProtectedMetadata(original, restored);

      final path = await restartedStorage.getRecordingPath(
        restored,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );

      expect(
        await sourceFile.readAsBytes(),
        originalBytes,
      );

      expect(
        await restartedStorage.verifyRecordingIntegrity(
          restored.id,
        ),
        isTrue,
      );
    });
  });
}
