import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_capture_end_reason.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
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

  AudioMetadata interruptedMetadata() {
    return AudioMetadata(
      source: AudioSource.microphone,
      originalFileName: 'capture.wav',
      acquiredAt: acquiredAt,
      captureEndReason: AudioCaptureEndReason.recorderPaused,
      captureEndedAt: endedAt,
      interruptionDetectedAt: interruptedAt,
      wasRecovered: true,
      captureWarning: 'Recording was interrupted.',
    );
  }

  void expectInterruptedMetadata(AudioMetadata? metadata) {
    expect(metadata, isNotNull);
    expect(
      metadata!.captureEndReason,
      AudioCaptureEndReason.recorderPaused,
    );
    expect(metadata.acquiredAt, acquiredAt);
    expect(metadata.captureEndedAt, endedAt);
    expect(metadata.interruptionDetectedAt, interruptedAt);
    expect(metadata.wasRecovered, isTrue);
    expect(
      metadata.captureWarning,
      'Recording was interrupted.',
    );
    expect(metadata.wasInterrupted, isTrue);
    expect(metadata.requiresCaptureReview, isTrue);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'soundscope_capture_outcome_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      directory,
    );

    storage = RecordingStorageService.forTesting(
      appDirectory: directory,
      pregnancyStorage: pregnancyStorage,
    );

    sourceFile = File('${directory.path}/capture.wav');

    await sourceFile.writeAsBytes(
      WavFixtureBuilder.pcmWav(),
    );
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  group('Capture outcome persistence', () {
    test('Preserves interrupted capture during saving', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      expectInterruptedMetadata(recording.audioMetadata);
    });

    test('Successful inspection preserves interruption', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      expect(
        recording.audioMetadata!.hasSuccessfulInspection,
        isTrue,
      );

      expectInterruptedMetadata(recording.audioMetadata);
    });

    test('Preserves metadata after reloading from disk', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      final restored = await storage.getRecordingById(
        recording.id,
      );

      expectInterruptedMetadata(restored.audioMetadata);
    });

    test('Preserves metadata in a new storage instance', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      final restartedStorage = RecordingStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final restored = await restartedStorage.getRecordingById(recording.id);

      expectInterruptedMetadata(restored.audioMetadata);
    });

    test('Preserves normal recording completion', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: AudioMetadata(
          source: AudioSource.microphone,
          captureEndReason: AudioCaptureEndReason.userStopped,
          captureEndedAt: endedAt,
          wasRecovered: false,
        ),
      );

      expect(recording.audioMetadata!.endedNormally, isTrue);
      expect(recording.audioMetadata!.wasRecovered, isFalse);
      expect(
        recording.audioMetadata!.requiresCaptureReview,
        isFalse,
      );
    });

    test('Preserves stop failure classification', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: AudioMetadata(
          captureEndReason: AudioCaptureEndReason.stopFailure,
          captureEndedAt: endedAt,
          wasRecovered: true,
          captureWarning: 'Finalization failed.',
        ),
      );

      expect(
        recording.audioMetadata!.captureEndReason,
        AudioCaptureEndReason.stopFailure,
      );

      expect(
        recording.audioMetadata!.requiresCaptureReview,
        isTrue,
      );
    });

    test('Does not invent missing capture outcomes', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
      );

      expect(
        recording.audioMetadata!.captureEndReason,
        AudioCaptureEndReason.unknown,
      );

      expect(recording.audioMetadata!.wasRecovered, isNull);
      expect(recording.audioMetadata!.captureEndedAt, isNull);
    });
  });

  group('Original audio integrity', () {
    test('Interrupted capture retains original bytes', () async {
      final originalBytes = await sourceFile.readAsBytes();

      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      final savedPath = await storage.getRecordingPath(
        recording,
      );

      expect(
        await File(savedPath).readAsBytes(),
        originalBytes,
      );

      expectInterruptedMetadata(recording.audioMetadata);
    });

    test('Interrupted capture passes checksum verification', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 1),
        audioMetadata: interruptedMetadata(),
      );

      expect(
        await storage.verifyRecordingIntegrity(recording.id),
        isTrue,
      );
    });

    test('Measured duration and interruption coexist', () async {
      final recording = await storage.saveRecording(
        sourcePath: sourceFile.path,
        createdAt: acquiredAt,
        duration: const Duration(seconds: 3),
        audioMetadata: interruptedMetadata(),
      );

      expect(recording.hasMeasuredDuration, isTrue);

      expect(
        recording.effectiveDuration,
        const Duration(seconds: 1),
      );

      expect(
        recording.duration,
        const Duration(seconds: 3),
      );

      expectInterruptedMetadata(recording.audioMetadata);
    });
  });
}
