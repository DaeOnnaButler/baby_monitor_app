import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';

void main() {
  group('AudioFormatResolver', () {
    test('recognizes WAV extensions', () {
      expect(
        AudioFormatResolver.fromExtension('wav'),
        AudioFormat.wav,
      );
    });

    test('recognizes uppercase extensions', () {
      expect(
        AudioFormatResolver.fromExtension('WAV'),
        AudioFormat.wav,
      );
    });

    test('recognizes extensions with leading dots', () {
      expect(
        AudioFormatResolver.fromExtension('.m4a'),
        AudioFormat.m4a,
      );
    });

    test('trims surrounding whitespace', () {
      expect(
        AudioFormatResolver.fromExtension(' FLAC '),
        AudioFormat.flac,
      );
    });

    test('recognizes supported format extensions', () {
      final formats = {
        'wav': AudioFormat.wav,
        'm4a': AudioFormat.m4a,
        'aac': AudioFormat.aac,
        'mp3': AudioFormat.mp3,
        'flac': AudioFormat.flac,
        'ogg': AudioFormat.ogg,
        'opus': AudioFormat.opus,
        'caf': AudioFormat.caf,
        'aiff': AudioFormat.aiff,
        'pcm': AudioFormat.pcm,
      };

      for (final entry in formats.entries) {
        expect(
          AudioFormatResolver.fromExtension(entry.key),
          entry.value,
        );
      }
    });

    test('recognizes alternative extensions', () {
      expect(
        AudioFormatResolver.fromExtension('wave'),
        AudioFormat.wav,
      );
      expect(
        AudioFormatResolver.fromExtension('aif'),
        AudioFormat.aiff,
      );
      expect(
        AudioFormatResolver.fromExtension('aifc'),
        AudioFormat.aiff,
      );
      expect(
        AudioFormatResolver.fromExtension('oga'),
        AudioFormat.ogg,
      );
    });

    test('returns unknown for unsupported extensions', () {
      expect(
        AudioFormatResolver.fromExtension('pdf'),
        AudioFormat.unknown,
      );
    });

    test('returns unknown for empty extensions', () {
      expect(
        AudioFormatResolver.fromExtension(''),
        AudioFormat.unknown,
      );
    });

    test('recognizes formats from file names', () {
      expect(
        AudioFormatResolver.fromFileName('recording.wav'),
        AudioFormat.wav,
      );
    });

    test('recognizes formats from Unix paths', () {
      expect(
        AudioFormatResolver.fromFileName(
          '/tmp/audio/recording.FLAC',
        ),
        AudioFormat.flac,
      );
    });

    test('recognizes formats from Windows paths', () {
      expect(
        AudioFormatResolver.fromFileName(
          r'C:\audio\recording.mp3',
        ),
        AudioFormat.mp3,
      );
    });

    test('handles file names containing multiple dots', () {
      expect(
        AudioFormatResolver.fromFileName(
          'recording.session.01.wav',
        ),
        AudioFormat.wav,
      );
    });

    test('handles file names without extensions', () {
      expect(
        AudioFormatResolver.fromFileName('recording'),
        AudioFormat.unknown,
      );
    });

    test('handles trailing dots', () {
      expect(
        AudioFormatResolver.fromFileName('recording.'),
        AudioFormat.unknown,
      );
    });

    test('handles hidden files without extensions', () {
      expect(
        AudioFormatResolver.fromFileName('.recording'),
        AudioFormat.unknown,
      );
    });
  });

  group('AudioFormatExtension', () {
    test('provides labels for every format', () {
      for (final format in AudioFormat.values) {
        expect(format.label, isNotEmpty);
      }
    });

    test('provides canonical file extensions', () {
      expect(AudioFormat.wav.fileExtension, 'wav');
      expect(AudioFormat.m4a.fileExtension, 'm4a');
      expect(AudioFormat.flac.fileExtension, 'flac');
    });

    test('unknown format has no canonical extension', () {
      expect(AudioFormat.unknown.fileExtension, isNull);
    });

    test('identifies raw PCM correctly', () {
      expect(AudioFormat.pcm.isRawPcm, isTrue);
      expect(AudioFormat.wav.isRawPcm, isFalse);
    });

    test('identifies WAV containers correctly', () {
      expect(AudioFormat.wav.isWaveContainer, isTrue);
      expect(AudioFormat.pcm.isWaveContainer, isFalse);
    });
  });
}
