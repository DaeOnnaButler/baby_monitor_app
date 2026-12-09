import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';

void main() {
  group('AudioSourceResolver', () {
    test('recognizes microphone recordings', () {
      expect(
        AudioSourceResolver.fromValue('microphone'),
        AudioSource.microphone,
      );
    });

    test('recognizes external audio imports', () {
      expect(
        AudioSourceResolver.fromValue('externalImport'),
        AudioSource.externalImport,
      );
    });

    test('recognizes synthetic test recordings', () {
      expect(
        AudioSourceResolver.fromValue('synthetic'),
        AudioSource.synthetic,
      );
    });

    test('recognizes unknown sources', () {
      expect(
        AudioSourceResolver.fromValue('unknown'),
        AudioSource.unknown,
      );
    });

    test('handles missing legacy source information', () {
      expect(
        AudioSourceResolver.fromValue(null),
        AudioSource.unknown,
      );
    });

    test('handles unsupported source values', () {
      expect(
        AudioSourceResolver.fromValue('unsupported'),
        AudioSource.unknown,
      );
    });

    test('all source values survive serialization', () {
      for (final source in AudioSource.values) {
        expect(
          AudioSourceResolver.fromValue(source.name),
          source,
        );
      }
    });
  });

  group('AudioSourceExtension', () {
    test('provides labels for all audio sources', () {
      for (final source in AudioSource.values) {
        expect(source.label, isNotEmpty);
      }
    });

    test('identifies imported recordings correctly', () {
      for (final source in AudioSource.values) {
        expect(
          source.isImported,
          source == AudioSource.externalImport,
        );
      }
    });

    test('identifies synthetic recordings correctly', () {
      for (final source in AudioSource.values) {
        expect(
          source.isSynthetic,
          source == AudioSource.synthetic,
        );
      }
    });

    test('identifies microphone recordings correctly', () {
      for (final source in AudioSource.values) {
        expect(
          source.isMicrophone,
          source == AudioSource.microphone,
        );
      }
    });
  });
}
