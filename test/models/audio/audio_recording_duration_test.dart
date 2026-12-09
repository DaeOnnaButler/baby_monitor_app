import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';

void main() {
  const estimatedDuration = Duration(seconds: 30);

  const measuredDuration = Duration(
    seconds: 28,
    milliseconds: 750,
    microseconds: 125,
  );

  AudioRecording createRecording({
    AudioMetadata? metadata,
    Duration duration = estimatedDuration,
  }) {
    return AudioRecording(
      id: 'duration-test-001',
      name: 'Duration test',
      fileName: 'duration-test.wav',
      createdAt: DateTime.utc(2026, 12, 8),
      duration: duration,
      audioMetadata: metadata,
    );
  }

  AudioMetadata measuredMetadata({
    Duration? duration = measuredDuration,
  }) {
    return AudioMetadata(
      duration: duration,
      inspectionStatus: AudioInspectionStatus.inspected,
      inspectedAt: DateTime.utc(2026, 12, 8),
    );
  }

  group('Measured recording duration', () {
    test('Recognizes successfully measured duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      expect(recording.hasMeasuredDuration, isTrue);
    });

    test('Prefers measured duration over estimate', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      expect(recording.effectiveDuration, measuredDuration);
    });

    test('Preserves original estimated duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      expect(recording.duration, estimatedDuration);
    });

    test('Provides measured duration label', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      expect(
        recording.durationSourceLabel,
        'Measured duration',
      );
    });

    test('Preserves microsecond precision', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      expect(
        recording.effectiveDuration.inMicroseconds,
        28750125,
      );
    });

    test('Supports measured zero duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(
          duration: Duration.zero,
        ),
      );

      expect(recording.hasMeasuredDuration, isTrue);
      expect(recording.effectiveDuration, Duration.zero);
    });

    test('Falls back when inspected duration is absent', () {
      final recording = createRecording(
        metadata: measuredMetadata(duration: null),
      );

      expect(recording.hasMeasuredDuration, isFalse);
      expect(recording.effectiveDuration, estimatedDuration);
    });
  });

  group('Estimated recording duration', () {
    test('Supports recordings without metadata', () {
      final recording = createRecording();

      expect(recording.hasMeasuredDuration, isFalse);
      expect(recording.effectiveDuration, estimatedDuration);
    });

    test('Provides estimated duration label', () {
      final recording = createRecording();

      expect(
        recording.durationSourceLabel,
        'Estimated duration',
      );
    });

    test('Does not trust uninspected duration', () {
      final recording = createRecording(
        metadata: AudioMetadata(
          duration: measuredDuration,
          inspectionStatus: AudioInspectionStatus.notInspected,
        ),
      );

      expect(recording.hasMeasuredDuration, isFalse);
      expect(recording.effectiveDuration, estimatedDuration);
    });

    test('Falls back for unsupported formats', () {
      final recording = createRecording(
        metadata: AudioMetadata(
          duration: measuredDuration,
          inspectionStatus: AudioInspectionStatus.unsupportedFormat,
        ),
      );

      expect(recording.hasMeasuredDuration, isFalse);
      expect(recording.effectiveDuration, estimatedDuration);
    });

    test('Falls back for invalid audio', () {
      final recording = createRecording(
        metadata: AudioMetadata(
          duration: measuredDuration,
          inspectionStatus: AudioInspectionStatus.invalidAudio,
        ),
      );

      expect(recording.hasMeasuredDuration, isFalse);
      expect(recording.effectiveDuration, estimatedDuration);
    });

    test('Supports zero estimated duration', () {
      final recording = createRecording(
        duration: Duration.zero,
      );

      expect(recording.effectiveDuration, Duration.zero);
      expect(recording.hasMeasuredDuration, isFalse);
    });
  });

  group('Duration persistence and compatibility', () {
    test('Loads legacy recording duration', () {
      final recording = AudioRecording.fromJson({
        'id': 'legacy-duration',
        'name': 'Legacy recording',
        'fileName': 'legacy.m4a',
        'createdAt': '2026-11-01T10:00:00.000Z',
        'durationMilliseconds': 15000,
      });

      expect(
        recording.effectiveDuration,
        const Duration(seconds: 15),
      );

      expect(recording.hasMeasuredDuration, isFalse);
    });

    test('Preserves measured duration through JSON', () {
      final original = createRecording(
        metadata: measuredMetadata(),
      );

      final restored = AudioRecording.fromJson(
        original.toJson(),
      );

      expect(restored.hasMeasuredDuration, isTrue);
      expect(restored.effectiveDuration, measuredDuration);
    });

    test('Preserves original estimate through JSON', () {
      final original = createRecording(
        metadata: measuredMetadata(),
      );

      final restored = AudioRecording.fromJson(
        original.toJson(),
      );

      expect(restored.duration, estimatedDuration);
    });

    test('Does not duplicate derived duration in JSON', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      final json = recording.toJson();

      expect(json['durationMilliseconds'], 30000);
      expect(json.containsKey('effectiveDuration'), isFalse);
      expect(json.containsKey('hasMeasuredDuration'), isFalse);
      expect(json.containsKey('durationSourceLabel'), isFalse);
    });

    test('Personal edits preserve measured duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      final updated = recording.copyWith(
        name: 'Updated memory',
        notes: 'Updated notes',
        isFavorite: true,
      );

      expect(updated.effectiveDuration, measuredDuration);
      expect(updated.duration, estimatedDuration);
      expect(updated.hasMeasuredDuration, isTrue);
    });

    test('Pregnancy assignment preserves measured duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      );

      final updated = recording.copyWith(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-001'],
      );

      expect(updated.effectiveDuration, measuredDuration);
      expect(updated.duration, estimatedDuration);
    });

    test('Unassignment preserves measured duration', () {
      final recording = createRecording(
        metadata: measuredMetadata(),
      ).copyWith(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-001'],
      );

      final updated = recording.copyWith(
        clearPregnancy: true,
      );

      expect(updated.effectiveDuration, measuredDuration);
      expect(updated.hasMeasuredDuration, isTrue);
      expect(updated.isUnassigned, isTrue);
    });
  });
}
