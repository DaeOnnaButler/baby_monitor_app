import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_capture_end_reason.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';

void main() {
  group('Capture end reason classifications', () {
    test('Contains six completion classifications', () {
      expect(AudioCaptureEndReason.values.length, 6);
    });

    test('Unknown outcome is not a known outcome', () {
      expect(
        AudioCaptureEndReason.unknown.hasKnownOutcome,
        isFalse,
      );
    });

    test('User stop is a normal completion', () {
      expect(
        AudioCaptureEndReason.userStopped.endedNormally,
        isTrue,
      );
    });

    test('Unexpected pause is an interruption', () {
      expect(
        AudioCaptureEndReason.recorderPaused.wasInterrupted,
        isTrue,
      );
    });

    test('Unexpected stop is an interruption', () {
      expect(
        AudioCaptureEndReason.recorderStopped.wasInterrupted,
        isTrue,
      );
    });

    test('Stop failure requires review', () {
      expect(
        AudioCaptureEndReason.stopFailure.requiresReview,
        isTrue,
      );
    });

    test('Normal completion does not require review', () {
      expect(
        AudioCaptureEndReason.userStopped.requiresReview,
        isFalse,
      );
    });

    test('Every classification has a label', () {
      for (final reason in AudioCaptureEndReason.values) {
        expect(reason.label.trim(), isNotEmpty);
      }
    });

    test('Resolves every serialized classification', () {
      for (final reason in AudioCaptureEndReason.values) {
        expect(
          AudioCaptureEndReasonResolver.fromValue(reason.name),
          reason,
        );
      }
    });

    test('Missing classification resolves to unknown', () {
      expect(
        AudioCaptureEndReasonResolver.fromValue(null),
        AudioCaptureEndReason.unknown,
      );
    });

    test('Unrecognized classification resolves to unknown', () {
      expect(
        AudioCaptureEndReasonResolver.fromValue('futureReason'),
        AudioCaptureEndReason.unknown,
      );
    });
  });

  group('Capture outcome metadata', () {
    test('Legacy metadata has unknown capture outcome', () {
      final metadata = AudioMetadata.fromJson({});

      expect(
        metadata.captureEndReason,
        AudioCaptureEndReason.unknown,
      );

      expect(metadata.hasKnownCaptureOutcome, isFalse);
      expect(metadata.endedNormally, isFalse);
    });

    test('Legacy recovery status remains unknown', () {
      final metadata = AudioMetadata.fromJson({});

      expect(metadata.wasRecovered, isNull);
    });

    test('Normal capture is recognized', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.userStopped,
        wasRecovered: false,
      );

      expect(metadata.endedNormally, isTrue);
      expect(metadata.requiresCaptureReview, isFalse);
    });

    test('Unexpected pause requires review', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.recorderPaused,
      );

      expect(metadata.wasInterrupted, isTrue);
      expect(metadata.requiresCaptureReview, isTrue);
    });

    test('Unexpected stop requires review', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.recorderStopped,
      );

      expect(metadata.wasInterrupted, isTrue);
      expect(metadata.requiresCaptureReview, isTrue);
    });

    test('Finalization failure requires review', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.stopFailure,
      );

      expect(metadata.requiresCaptureReview, isTrue);
      expect(metadata.endedNormally, isFalse);
    });

    test('Interruption timestamp preserves interruption evidence', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.stopFailure,
        interruptionDetectedAt: DateTime.utc(2026, 12, 8),
      );

      expect(metadata.wasInterrupted, isTrue);
    });

    test('Recovered recording requires review', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.userStopped,
        wasRecovered: true,
      );

      expect(metadata.requiresCaptureReview, isTrue);
      expect(metadata.endedNormally, isFalse);
    });

    test('Capture warning requires review', () {
      final metadata = AudioMetadata(
        captureWarning: 'Recording may be incomplete.',
      );

      expect(metadata.hasCaptureWarning, isTrue);
      expect(metadata.requiresCaptureReview, isTrue);
    });

    test('Blank warning is not treated as a warning', () {
      final metadata = AudioMetadata(
        captureWarning: '   ',
      );

      expect(metadata.hasCaptureWarning, isFalse);
    });

    test('Successful inspection does not erase interruption', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.recorderPaused,
        inspectionStatus: AudioInspectionStatus.inspected,
      );

      expect(metadata.hasSuccessfulInspection, isTrue);
      expect(metadata.requiresCaptureReview, isTrue);
    });

    test('Normal completion does not imply valid audio', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.userStopped,
        inspectionStatus: AudioInspectionStatus.invalidAudio,
      );

      expect(metadata.endedNormally, isTrue);
      expect(metadata.hasSuccessfulInspection, isFalse);
    });
  });

  group('Capture metadata serialization', () {
    test('Preserves all acquisition outcome fields', () {
      final endedAt = DateTime.utc(2026, 12, 8, 10, 30);
      final interruptedAt = DateTime.utc(2026, 12, 8, 10, 29);

      final original = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.recorderPaused,
        captureEndedAt: endedAt,
        interruptionDetectedAt: interruptedAt,
        wasRecovered: true,
        captureWarning: 'Interrupted recording.',
      );

      final restored = AudioMetadata.fromJson(
        original.toJson(),
      );

      expect(restored.captureEndReason, original.captureEndReason);
      expect(restored.captureEndedAt, endedAt);
      expect(restored.interruptionDetectedAt, interruptedAt);
      expect(restored.wasRecovered, isTrue);
      expect(restored.captureWarning, original.captureWarning);
    });

    test('Serializes explicit false recovery status', () {
      final metadata = AudioMetadata(
        wasRecovered: false,
      );

      expect(metadata.toJson()['wasRecovered'], isFalse);
    });

    test('Omits absent acquisition outcome fields', () {
      final json = AudioMetadata().toJson();

      expect(json.containsKey('captureEndReason'), isFalse);
      expect(json.containsKey('captureEndedAt'), isFalse);
      expect(json.containsKey('interruptionDetectedAt'), isFalse);
      expect(json.containsKey('wasRecovered'), isFalse);
      expect(json.containsKey('captureWarning'), isFalse);
    });

    test('Serializes timestamps in UTC', () {
      final metadata = AudioMetadata(
        captureEndedAt: DateTime.parse(
          '2026-12-08T10:30:00-10:00',
        ),
      );

      expect(
        metadata.toJson()['captureEndedAt'],
        '2026-12-08T20:30:00.000Z',
      );
    });

    test('Unknown future classification preserves warning', () {
      final metadata = AudioMetadata.fromJson({
        'captureEndReason': 'futureClassification',
        'captureWarning': 'Review required.',
      });

      expect(
        metadata.captureEndReason,
        AudioCaptureEndReason.unknown,
      );

      expect(metadata.requiresCaptureReview, isTrue);
    });
  });
}
