import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';

void main() {
  final inspectionTime = DateTime.utc(
    2026,
    12,
    8,
    12,
  );

  group('Default inspection metadata', () {
    test('defaults to notInspected', () {
      final metadata = AudioMetadata();

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.notInspected,
      );
    });

    test('defaults to no inspection attempt timestamp', () {
      expect(
        AudioMetadata().inspectionAttemptedAt,
        isNull,
      );
    });

    test('defaults to no inspection message', () {
      expect(
        AudioMetadata().inspectionMessage,
        isNull,
      );
    });

    test('defaults to no successful inspection', () {
      expect(
        AudioMetadata().hasSuccessfulInspection,
        isFalse,
      );
    });

    test('defaults to no attempted inspection', () {
      expect(
        AudioMetadata().hasAttemptedInspection,
        isFalse,
      );
    });

    test('defaults to no inspection limitation', () {
      expect(
        AudioMetadata().hasInspectionLimitation,
        isFalse,
      );
    });
  });

  group('Successful inspection', () {
    test('supports explicit successful status', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.inspected,
        inspectedAt: inspectionTime,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isTrue,
      );

      expect(
        metadata.hasAttemptedInspection,
        isTrue,
      );
    });

    test('successful inspection has no limitation', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.inspected,
      );

      expect(
        metadata.hasInspectionLimitation,
        isFalse,
      );
    });

    test('preserves successful inspection timestamp', () {
      final metadata = AudioMetadata(
        inspectedAt: inspectionTime,
      );

      expect(
        metadata.inspectedAt,
        inspectionTime,
      );
    });

    test('defaults attempted time to inspection time', () {
      final metadata = AudioMetadata(
        inspectedAt: inspectionTime,
      );

      expect(
        metadata.inspectionAttemptedAt,
        inspectionTime,
      );
    });

    test('supports a separate attempt timestamp', () {
      final attemptedAt = inspectionTime.subtract(
        const Duration(seconds: 2),
      );

      final metadata = AudioMetadata(
        inspectedAt: inspectionTime,
        inspectionAttemptedAt: attemptedAt,
      );

      expect(
        metadata.inspectionAttemptedAt,
        attemptedAt,
      );
    });
  });

  group('Unsupported audio inspection', () {
    test('supports unsupported format status', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.unsupportedFormat,
      );
    });

    test('unsupported format is an attempted inspection', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
      );

      expect(
        metadata.hasAttemptedInspection,
        isTrue,
      );
    });

    test('unsupported format has a limitation', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
      );

      expect(
        metadata.hasInspectionLimitation,
        isTrue,
      );
    });

    test('unsupported format is not successful', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isFalse,
      );
    });

    test('unsupported format preserves attempt timestamp', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
        inspectionAttemptedAt: inspectionTime,
      );

      expect(
        metadata.inspectionAttemptedAt,
        inspectionTime,
      );

      expect(metadata.inspectedAt, isNull);
    });
  });

  group('Invalid audio inspection', () {
    test('supports invalid audio status', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.invalidAudio,
      );

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.invalidAudio,
      );
    });

    test('invalid audio is not successful', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.invalidAudio,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isFalse,
      );
    });

    test('invalid audio has a limitation', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.invalidAudio,
      );

      expect(
        metadata.hasInspectionLimitation,
        isTrue,
      );
    });

    test('invalid audio can retain an explanation', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.invalidAudio,
        inspectionMessage: 'Invalid RIFF container size.',
      );

      expect(
        metadata.inspectionMessage,
        'Invalid RIFF container size.',
      );

      expect(
        metadata.hasInspectionMessage,
        isTrue,
      );
    });
  });

  group('Inspection messages', () {
    test('recognizes a nonempty message', () {
      final metadata = AudioMetadata(
        inspectionMessage: 'Unsupported encoding.',
      );

      expect(
        metadata.hasInspectionMessage,
        isTrue,
      );
    });

    test('null message is absent', () {
      expect(
        AudioMetadata().hasInspectionMessage,
        isFalse,
      );
    });

    test('empty message is absent', () {
      expect(
        AudioMetadata(
          inspectionMessage: '',
        ).hasInspectionMessage,
        isFalse,
      );
    });

    test('whitespace message is absent', () {
      expect(
        AudioMetadata(
          inspectionMessage: '   ',
        ).hasInspectionMessage,
        isFalse,
      );
    });
  });

  group('Inspection JSON serialization', () {
    for (final status in AudioInspectionStatus.values) {
      test('round trip preserves ${status.name}', () {
        final original = AudioMetadata(
          inspectionStatus: status,
        );

        final restored = AudioMetadata.fromJson(
          original.toJson(),
        );

        expect(
          restored.inspectionStatus,
          status,
        );

        expect(
          restored.toJson(),
          original.toJson(),
        );
      });
    }

    test('serializes status using enum name', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.unsupportedFormat,
      );

      expect(
        metadata.toJson()['inspectionStatus'],
        'unsupportedFormat',
      );
    });

    test('serializes inspection attempt in UTC', () {
      final metadata = AudioMetadata(
        inspectionAttemptedAt: inspectionTime,
      );

      expect(
        metadata.toJson()['inspectionAttemptedAt'],
        inspectionTime.toIso8601String(),
      );
    });

    test('restores inspection attempt timestamp', () {
      final original = AudioMetadata(
        inspectionAttemptedAt: inspectionTime,
      );

      final restored = AudioMetadata.fromJson(
        original.toJson(),
      );

      expect(
        restored.inspectionAttemptedAt,
        inspectionTime,
      );

      expect(
        restored.inspectionAttemptedAt!.isUtc,
        isTrue,
      );
    });

    test('preserves inspection message', () {
      final original = AudioMetadata(
        inspectionMessage: 'Unsupported encoding.',
      );

      final restored = AudioMetadata.fromJson(
        original.toJson(),
      );

      expect(
        restored.inspectionMessage,
        original.inspectionMessage,
      );
    });
  });

  group('Backward compatibility', () {
    test('legacy metadata defaults to notInspected', () {
      final metadata = AudioMetadata.fromJson({});

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.notInspected,
      );
    });

    test('legacy inspectedAt implies successful inspection', () {
      final metadata = AudioMetadata.fromJson({
        'inspectedAt': inspectionTime.toIso8601String(),
      });

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.inspected,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isTrue,
      );
    });

    test('legacy inspection time becomes attempt time', () {
      final metadata = AudioMetadata.fromJson({
        'inspectedAt': inspectionTime.toIso8601String(),
      });

      expect(
        metadata.inspectionAttemptedAt,
        inspectionTime,
      );
    });

    test('unknown status defaults safely', () {
      final metadata = AudioMetadata.fromJson({
        'inspectionStatus': 'futureStatus',
      });

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.notInspected,
      );
    });

    test('explicit status takes precedence over legacy inference', () {
      final metadata = AudioMetadata.fromJson({
        'inspectionStatus': 'invalidAudio',
        'inspectedAt': inspectionTime.toIso8601String(),
      });

      expect(
        metadata.inspectionStatus,
        AudioInspectionStatus.invalidAudio,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isFalse,
      );
    });

    test('integrity remains independent of inspection', () {
      final metadata = AudioMetadata(
        inspectionStatus: AudioInspectionStatus.invalidAudio,
        sha256Checksum: List.filled(64, 'a').join(),
      );

      expect(
        metadata.hasIntegrityChecksum,
        isTrue,
      );

      expect(
        metadata.hasSuccessfulInspection,
        isFalse,
      );
    });
  });
}
