import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_capture_end_reason.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';

void main() {
  group('Startup failure classification', () {
    const reason = AudioCaptureEndReason.startupFailure;

    test('Has a descriptive label', () {
      expect(reason.label, 'Recording startup failure');
    });

    test('Requires review', () {
      expect(reason.requiresReview, isTrue);
    });

    test('Is not classified as normal completion', () {
      expect(reason.endedNormally, isFalse);
    });

    test('Is a known capture outcome', () {
      expect(reason.hasKnownOutcome, isTrue);
    });

    test('Is distinct from a confirmed recorder interruption', () {
      expect(reason.wasInterrupted, isFalse);
    });

    test('Can be resolved from its serialized value', () {
      expect(
        AudioCaptureEndReasonResolver.fromValue('startupFailure'),
        reason,
      );
    });
  });

  group('Startup failure metadata', () {
    test('Startup failure metadata requires capture review', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.startupFailure,
      );

      expect(metadata.requiresCaptureReview, isTrue);
      expect(metadata.endedNormally, isFalse);
      expect(metadata.hasKnownCaptureOutcome, isTrue);
    });

    test('Startup failure metadata survives JSON round trip', () {
      final metadata = AudioMetadata(
        captureEndReason: AudioCaptureEndReason.startupFailure,
        captureEndedAt: DateTime.utc(2026, 12, 8, 12),
        wasRecovered: true,
        captureWarning: 'Recorder startup failed.',
      );

      final restored = AudioMetadata.fromJson(metadata.toJson());

      expect(
        restored.captureEndReason,
        AudioCaptureEndReason.startupFailure,
      );

      expect(restored.wasRecovered, isTrue);
      expect(restored.requiresCaptureReview, isTrue);
      expect(restored.endedNormally, isFalse);
      expect(restored.toJson(), metadata.toJson());
    });
  });
}
