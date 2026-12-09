import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_inspection_status.dart';

void main() {
  group('AudioInspectionStatus', () {
    test('contains four inspection statuses', () {
      expect(
        AudioInspectionStatus.values.length,
        4,
      );
    });

    test('contains notInspected status', () {
      expect(
        AudioInspectionStatus.notInspected.name,
        'notInspected',
      );
    });

    test('contains inspected status', () {
      expect(
        AudioInspectionStatus.inspected.name,
        'inspected',
      );
    });

    test('contains unsupportedFormat status', () {
      expect(
        AudioInspectionStatus.unsupportedFormat.name,
        'unsupportedFormat',
      );
    });

    test('contains invalidAudio status', () {
      expect(
        AudioInspectionStatus.invalidAudio.name,
        'invalidAudio',
      );
    });
  });

  group('Inspection status labels', () {
    test('not inspected label', () {
      expect(
        AudioInspectionStatus.notInspected.label,
        'Not inspected',
      );
    });

    test('successful inspection label', () {
      expect(
        AudioInspectionStatus.inspected.label,
        'Successfully inspected',
      );
    });

    test('unsupported format label', () {
      expect(
        AudioInspectionStatus.unsupportedFormat.label,
        'Unsupported audio format',
      );
    });

    test('invalid audio label', () {
      expect(
        AudioInspectionStatus.invalidAudio.label,
        'Invalid audio structure',
      );
    });

    test('all statuses have descriptions', () {
      for (final status in AudioInspectionStatus.values) {
        expect(
          status.description.trim(),
          isNotEmpty,
        );
      }
    });

    test('all status labels are unique', () {
      final labels =
          AudioInspectionStatus.values.map((status) => status.label).toSet();

      expect(labels.length, 4);
    });
  });

  group('Inspection status helpers', () {
    test('only inspected is successful', () {
      for (final status in AudioInspectionStatus.values) {
        expect(
          status.isSuccessful,
          status == AudioInspectionStatus.inspected,
        );
      }
    });

    test('notInspected has no inspection attempt', () {
      expect(
        AudioInspectionStatus.notInspected.hasAttemptedInspection,
        isFalse,
      );
    });

    test('inspected has an inspection attempt', () {
      expect(
        AudioInspectionStatus.inspected.hasAttemptedInspection,
        isTrue,
      );
    });

    test('unsupported format has an inspection attempt', () {
      expect(
        AudioInspectionStatus.unsupportedFormat.hasAttemptedInspection,
        isTrue,
      );
    });

    test('invalid audio has an inspection attempt', () {
      expect(
        AudioInspectionStatus.invalidAudio.hasAttemptedInspection,
        isTrue,
      );
    });

    test('unsupported format has a limitation', () {
      expect(
        AudioInspectionStatus.unsupportedFormat.hasInspectionLimitation,
        isTrue,
      );
    });

    test('invalid audio has a limitation', () {
      expect(
        AudioInspectionStatus.invalidAudio.hasInspectionLimitation,
        isTrue,
      );
    });

    test('successful inspection has no limitation', () {
      expect(
        AudioInspectionStatus.inspected.hasInspectionLimitation,
        isFalse,
      );
    });

    test('not inspected has no reported limitation', () {
      expect(
        AudioInspectionStatus.notInspected.hasInspectionLimitation,
        isFalse,
      );
    });

    test('only unsupportedFormat is unsupported', () {
      for (final status in AudioInspectionStatus.values) {
        expect(
          status.isUnsupported,
          status == AudioInspectionStatus.unsupportedFormat,
        );
      }
    });

    test('only invalidAudio is invalid', () {
      for (final status in AudioInspectionStatus.values) {
        expect(
          status.isInvalid,
          status == AudioInspectionStatus.invalidAudio,
        );
      }
    });
  });

  group('AudioInspectionStatusResolver', () {
    for (final status in AudioInspectionStatus.values) {
      test('resolves ${status.name}', () {
        expect(
          AudioInspectionStatusResolver.fromValue(
            status.name,
          ),
          status,
        );
      });
    }

    test('null defaults to notInspected', () {
      expect(
        AudioInspectionStatusResolver.fromValue(null),
        AudioInspectionStatus.notInspected,
      );
    });

    test('empty value defaults to notInspected', () {
      expect(
        AudioInspectionStatusResolver.fromValue(''),
        AudioInspectionStatus.notInspected,
      );
    });

    test('unknown value defaults to notInspected', () {
      expect(
        AudioInspectionStatusResolver.fromValue(
          'futureInspectionStatus',
        ),
        AudioInspectionStatus.notInspected,
      );
    });

    test('does not incorrectly interpret uppercase values', () {
      expect(
        AudioInspectionStatusResolver.fromValue(
          'INSPECTED',
        ),
        AudioInspectionStatus.notInspected,
      );
    });

    test('does not interpret display labels as stored values', () {
      expect(
        AudioInspectionStatusResolver.fromValue(
          'Successfully inspected',
        ),
        AudioInspectionStatus.notInspected,
      );
    });
  });
}
