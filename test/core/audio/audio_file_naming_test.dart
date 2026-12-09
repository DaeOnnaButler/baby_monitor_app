import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/core/audio/audio_file_naming.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';

void main() {
  group('AudioFileNaming format recognition', () {
    final supportedFormats = <String, AudioFormat>{
      'recording.wav': AudioFormat.wav,
      'recording.m4a': AudioFormat.m4a,
      'recording.aac': AudioFormat.aac,
      'recording.mp3': AudioFormat.mp3,
      'recording.flac': AudioFormat.flac,
      'recording.ogg': AudioFormat.ogg,
      'recording.opus': AudioFormat.opus,
      'recording.caf': AudioFormat.caf,
      'recording.aiff': AudioFormat.aiff,
      'recording.pcm': AudioFormat.pcm,
    };

    for (final entry in supportedFormats.entries) {
      test('recognizes ${entry.key}', () {
        expect(
          AudioFileNaming.formatFromPath(entry.key),
          entry.value,
        );
      });
    }

    test('recognizes uppercase extensions', () {
      expect(
        AudioFileNaming.formatFromPath('recording.WAV'),
        AudioFormat.wav,
      );
    });

    test('recognizes mixed-case extensions', () {
      expect(
        AudioFileNaming.formatFromPath('recording.FlAc'),
        AudioFormat.flac,
      );
    });

    test('recognizes files within Unix directories', () {
      expect(
        AudioFileNaming.formatFromPath(
          '/tmp/audio/recording.wav',
        ),
        AudioFormat.wav,
      );
    });

    test('recognizes files within Windows directories', () {
      expect(
        AudioFileNaming.formatFromPath(
          r'C:\audio\recording.mp3',
        ),
        AudioFormat.mp3,
      );
    });

    test('recognizes filenames containing multiple dots', () {
      expect(
        AudioFileNaming.formatFromPath(
          'recording.session.001.wav',
        ),
        AudioFormat.wav,
      );
    });

    test('recognizes WAVE alias', () {
      expect(
        AudioFileNaming.formatFromPath('recording.wave'),
        AudioFormat.wav,
      );
    });

    test('recognizes AIF alias', () {
      expect(
        AudioFileNaming.formatFromPath('recording.aif'),
        AudioFormat.aiff,
      );
    });

    test('handles unknown extensions', () {
      expect(
        AudioFileNaming.formatFromPath('recording.xyz'),
        AudioFormat.unknown,
      );
    });

    test('handles missing extensions', () {
      expect(
        AudioFileNaming.formatFromPath('recording'),
        AudioFormat.unknown,
      );
    });

    test('handles empty filenames', () {
      expect(
        AudioFileNaming.formatFromPath(''),
        AudioFormat.unknown,
      );
    });
  });

  group('AudioFileNaming storage extensions', () {
    test('preserves WAV storage extension', () {
      expect(
        AudioFileNaming.storageExtension('recording.wav'),
        'wav',
      );
    });

    test('preserves M4A storage extension', () {
      expect(
        AudioFileNaming.storageExtension('recording.m4a'),
        'm4a',
      );
    });

    test('preserves FLAC storage extension', () {
      expect(
        AudioFileNaming.storageExtension('recording.flac'),
        'flac',
      );
    });

    test('normalizes uppercase extensions', () {
      expect(
        AudioFileNaming.storageExtension('recording.MP3'),
        'mp3',
      );
    });

    test('normalizes recognized extension aliases', () {
      expect(
        AudioFileNaming.storageExtension('recording.wave'),
        'wav',
      );
    });

    test('uses binary extension for unknown formats', () {
      expect(
        AudioFileNaming.storageExtension('recording.xyz'),
        'bin',
      );
    });

    test('uses binary extension when extension is missing', () {
      expect(
        AudioFileNaming.storageExtension('recording'),
        'bin',
      );
    });

    test('does not mistake directory extensions for file extensions', () {
      expect(
        AudioFileNaming.storageExtension(
          '/tmp/folder.wav/recording',
        ),
        'bin',
      );
    });
  });

  group('AudioFileNaming safe storage filenames', () {
    test('generates a WAV storage filename', () {
      expect(
        AudioFileNaming.buildStorageFileName(
          recordingId: 'recording-001',
          sourcePath: '/tmp/original.wav',
        ),
        'recording-001.wav',
      );
    });

    test('generates an MP3 storage filename', () {
      expect(
        AudioFileNaming.buildStorageFileName(
          recordingId: 'recording-002',
          sourcePath: '/tmp/original.mp3',
        ),
        'recording-002.mp3',
      );
    });

    test('generates a binary filename for unknown formats', () {
      expect(
        AudioFileNaming.buildStorageFileName(
          recordingId: 'recording-003',
          sourcePath: 'unknown.xyz',
        ),
        'recording-003.bin',
      );
    });

    test('supports timestamp-based recording IDs', () {
      expect(
        AudioFileNaming.buildStorageFileName(
          recordingId: '1796731200000000_123456789',
          sourcePath: 'original.wav',
        ),
        '1796731200000000_123456789.wav',
      );
    });

    test('does not preserve unsafe source path components', () {
      expect(
        AudioFileNaming.buildStorageFileName(
          recordingId: 'safe-id',
          sourcePath: '../../private/original.wav',
        ),
        'safe-id.wav',
      );
    });

    test('rejects empty recording IDs', () {
      expect(
        () => AudioFileNaming.buildStorageFileName(
          recordingId: '',
          sourcePath: 'original.wav',
        ),
        throwsArgumentError,
      );
    });

    test('rejects directory traversal in recording IDs', () {
      expect(
        () => AudioFileNaming.buildStorageFileName(
          recordingId: '../unsafe',
          sourcePath: 'original.wav',
        ),
        throwsArgumentError,
      );
    });

    test('rejects Windows path separators in recording IDs', () {
      expect(
        () => AudioFileNaming.buildStorageFileName(
          recordingId: r'unsafe\recording',
          sourcePath: 'original.wav',
        ),
        throwsArgumentError,
      );
    });

    test('rejects spaces in recording IDs', () {
      expect(
        () => AudioFileNaming.buildStorageFileName(
          recordingId: 'unsafe recording',
          sourcePath: 'original.wav',
        ),
        throwsArgumentError,
      );
    });

    test('rejects extensions embedded in recording IDs', () {
      expect(
        () => AudioFileNaming.buildStorageFileName(
          recordingId: 'recording.wav',
          sourcePath: 'original.mp3',
        ),
        throwsArgumentError,
      );
    });
  });
}
