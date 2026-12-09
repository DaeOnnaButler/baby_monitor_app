import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';

void main() {
  final timestamp = DateTime.utc(2026, 12, 8, 12);
  final checksum = List.filled(64, 'a').join();

  AudioMetadata createMetadata() {
    return AudioMetadata(
      source: AudioSource.microphone,
      originalFileName: 'test_recording.wav',
      detectedFormat: AudioFormat.wav,
      codec: 'PCM',
      sampleRate: 44100,
      numChannels: 1,
      bitsPerSample: 16,
      bitRate: 705600,
      fileSizeBytes: 5292044,
      duration: const Duration(minutes: 1),
      deviceName: 'Test recording device',
      acquiredAt: timestamp,
      inspectedAt: timestamp.add(
        const Duration(minutes: 1),
      ),
      sha256Checksum: checksum,
      requestedSettings: AudioCaptureConfig.research.toJson(),
    );
  }

  group('Default and legacy metadata', () {
    test('defaults to unknown audio source', () {
      final metadata = AudioMetadata();

      expect(metadata.source, AudioSource.unknown);
      expect(metadata.hasKnownSource, isFalse);
    });

    test('defaults to unknown audio format', () {
      final metadata = AudioMetadata();

      expect(metadata.detectedFormat, AudioFormat.unknown);
      expect(metadata.hasKnownFormat, isFalse);
    });

    test('does not invent technical properties', () {
      final metadata = AudioMetadata();

      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.bitRate, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.hasTechnicalProperties, isFalse);
    });

    test('does not invent provenance information', () {
      final metadata = AudioMetadata();

      expect(metadata.originalFileName, isNull);
      expect(metadata.deviceName, isNull);
      expect(metadata.acquiredAt, isNull);
      expect(metadata.importedAt, isNull);
      expect(metadata.inspectedAt, isNull);
    });

    test('handles empty legacy JSON', () {
      final metadata = AudioMetadata.fromJson({});

      expect(metadata.source, AudioSource.unknown);
      expect(metadata.detectedFormat, AudioFormat.unknown);
      expect(metadata.hasTechnicalProperties, isFalse);
      expect(metadata.duration, isNull);
      expect(metadata.sha256Checksum, isNull);
    });

    test('handles unrecognized source and format values', () {
      final metadata = AudioMetadata.fromJson({
        'source': 'futureSource',
        'detectedFormat': 'futureFormat',
      });

      expect(metadata.source, AudioSource.unknown);
      expect(metadata.detectedFormat, AudioFormat.unknown);
    });
  });

  group('Technical audio properties', () {
    test('preserves measured technical properties', () {
      final metadata = createMetadata();

      expect(metadata.detectedFormat, AudioFormat.wav);
      expect(metadata.codec, 'PCM');
      expect(metadata.sampleRate, 44100);
      expect(metadata.numChannels, 1);
      expect(metadata.bitsPerSample, 16);
      expect(metadata.bitRate, 705600);
      expect(metadata.fileSizeBytes, 5292044);
    });

    test('identifies known audio properties', () {
      final metadata = createMetadata();

      expect(metadata.hasKnownFormat, isTrue);
      expect(metadata.hasKnownSource, isTrue);
      expect(metadata.hasTechnicalProperties, isTrue);
    });

    test('identifies mono recordings', () {
      final metadata = AudioMetadata(numChannels: 1);

      expect(metadata.isMono, isTrue);
      expect(metadata.isStereo, isFalse);
    });

    test('identifies stereo recordings', () {
      final metadata = AudioMetadata(numChannels: 2);

      expect(metadata.isMono, isFalse);
      expect(metadata.isStereo, isTrue);
    });

    test('handles unknown channel counts', () {
      final metadata = AudioMetadata();

      expect(metadata.isMono, isFalse);
      expect(metadata.isStereo, isFalse);
    });

    test('supports multichannel recordings', () {
      final metadata = AudioMetadata(numChannels: 4);

      expect(metadata.numChannels, 4);
      expect(metadata.isMono, isFalse);
      expect(metadata.isStereo, isFalse);
    });

    test('calculates Nyquist frequency', () {
      final metadata = AudioMetadata(sampleRate: 44100);

      expect(metadata.nyquistFrequency, 22050);
    });

    test('calculates Nyquist frequency at other rates', () {
      final metadata = AudioMetadata(sampleRate: 48000);

      expect(metadata.nyquistFrequency, 24000);
    });

    test('unknown sample rate has unknown Nyquist frequency', () {
      expect(
        AudioMetadata().nyquistFrequency,
        isNull,
      );
    });

    test('calculates file size in decimal megabytes', () {
      final metadata = AudioMetadata(
        fileSizeBytes: 5292044,
      );

      expect(
        metadata.fileSizeMegabytes,
        closeTo(5.292044, 0.000001),
      );
    });

    test('handles unknown file size', () {
      expect(
        AudioMetadata().fileSizeMegabytes,
        isNull,
      );
    });

    test('calculates fractional duration in seconds', () {
      final metadata = AudioMetadata(
        duration: const Duration(
          seconds: 2,
          milliseconds: 500,
        ),
      );

      expect(metadata.durationSeconds, 2.5);
    });

    test('handles unknown duration', () {
      expect(
        AudioMetadata().durationSeconds,
        isNull,
      );
    });
  });

  group('Recording provenance', () {
    test('identifies external audio imports', () {
      final metadata = AudioMetadata(
        source: AudioSource.externalImport,
        originalFileName: 'external_device.wav',
        importedAt: timestamp,
      );

      expect(metadata.isImported, isTrue);
      expect(metadata.isSynthetic, isFalse);
      expect(metadata.importedAt, timestamp);
      expect(
        metadata.originalFileName,
        'external_device.wav',
      );
    });

    test('identifies synthetic test audio', () {
      final metadata = AudioMetadata(
        source: AudioSource.synthetic,
      );

      expect(metadata.isSynthetic, isTrue);
      expect(metadata.isImported, isFalse);
    });

    test('identifies inspected recordings', () {
      final metadata = createMetadata();

      expect(metadata.hasBeenInspected, isTrue);
      expect(
        AudioMetadata().hasBeenInspected,
        isFalse,
      );
    });

    test('preserves acquisition and inspection timestamps', () {
      final metadata = createMetadata();

      expect(metadata.acquiredAt, timestamp);
      expect(
        metadata.inspectedAt,
        timestamp.add(const Duration(minutes: 1)),
      );
    });

    test('preserves device information', () {
      expect(
        createMetadata().deviceName,
        'Test recording device',
      );
    });
  });

  group('Requested versus actual recording settings', () {
    test('preserves requested recording configuration', () {
      final metadata = createMetadata();

      expect(metadata.hasRequestedSettings, isTrue);
      expect(metadata.requestedSettings!['mode'], 'research');
      expect(metadata.requestedSettings!['sampleRate'], 44100);
      expect(metadata.requestedSettings!['bitsPerSample'], 16);
    });

    test('does not infer actual properties from requests', () {
      final metadata = AudioMetadata(
        requestedSettings: AudioCaptureConfig.research.toJson(),
      );

      expect(metadata.hasRequestedSettings, isTrue);
      expect(metadata.sampleRate, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.detectedFormat, AudioFormat.unknown);
    });

    test('allows actual properties to differ from requests', () {
      final metadata = AudioMetadata(
        sampleRate: 48000,
        numChannels: 2,
        requestedSettings: AudioCaptureConfig.research.toJson(),
      );

      expect(metadata.sampleRate, 48000);
      expect(metadata.numChannels, 2);
      expect(metadata.requestedSettings!['sampleRate'], 44100);
      expect(metadata.requestedSettings!['numChannels'], 1);
    });

    test('handles missing requested settings', () {
      final metadata = AudioMetadata();

      expect(metadata.requestedSettings, isNull);
      expect(metadata.hasRequestedSettings, isFalse);
    });

    test('handles empty requested settings', () {
      final metadata = AudioMetadata(
        requestedSettings: {},
      );

      expect(metadata.hasRequestedSettings, isFalse);
    });

    test('copies requested settings defensively', () {
      final settings = <String, Object?>{
        'sampleRate': 44100,
      };

      final metadata = AudioMetadata(
        requestedSettings: settings,
      );

      settings['sampleRate'] = 48000;

      expect(
        metadata.requestedSettings!['sampleRate'],
        44100,
      );
    });

    test('requested settings cannot be modified', () {
      final metadata = createMetadata();

      expect(
        () => metadata.requestedSettings!['sampleRate'] = 48000,
        throwsUnsupportedError,
      );
    });

    test('rejects nested requested settings', () {
      expect(
        () => AudioMetadata(
          requestedSettings: {
            'nested': {'sampleRate': 44100},
          },
        ),
        throwsArgumentError,
      );
    });

    test('rejects nonfinite requested settings', () {
      expect(
        () => AudioMetadata(
          requestedSettings: {
            'invalid': double.nan,
          },
        ),
        throwsArgumentError,
      );

      expect(
        () => AudioMetadata(
          requestedSettings: {
            'invalid': double.infinity,
          },
        ),
        throwsArgumentError,
      );
    });
  });

  group('File integrity metadata', () {
    test('accepts valid SHA-256 hexadecimal checksums', () {
      final metadata = AudioMetadata(
        sha256Checksum: checksum,
      );

      expect(metadata.hasIntegrityChecksum, isTrue);
      expect(metadata.sha256Checksum, checksum);
    });

    test('handles missing checksums', () {
      final metadata = AudioMetadata();

      expect(metadata.sha256Checksum, isNull);
      expect(metadata.hasIntegrityChecksum, isFalse);
    });

    test('rejects checksums with invalid lengths', () {
      expect(
        () => AudioMetadata(
          sha256Checksum: 'abc123',
        ),
        throwsArgumentError,
      );
    });

    test('rejects nonhexadecimal checksums', () {
      expect(
        () => AudioMetadata(
          sha256Checksum: List.filled(64, 'z').join(),
        ),
        throwsArgumentError,
      );
    });

    test('serializes checksums in lowercase', () {
      final metadata = AudioMetadata(
        sha256Checksum: checksum.toUpperCase(),
      );

      expect(
        metadata.toJson()['sha256Checksum'],
        checksum,
      );
    });
  });

  group('Metadata validation', () {
    test('rejects invalid sample rates', () {
      expect(
        () => AudioMetadata(sampleRate: 0),
        throwsArgumentError,
      );

      expect(
        () => AudioMetadata(sampleRate: -44100),
        throwsArgumentError,
      );
    });

    test('rejects invalid channel counts', () {
      expect(
        () => AudioMetadata(numChannels: 0),
        throwsArgumentError,
      );

      expect(
        () => AudioMetadata(numChannels: -1),
        throwsArgumentError,
      );
    });

    test('rejects invalid bit depths', () {
      expect(
        () => AudioMetadata(bitsPerSample: 0),
        throwsArgumentError,
      );

      expect(
        () => AudioMetadata(bitsPerSample: -16),
        throwsArgumentError,
      );
    });

    test('rejects invalid bit rates', () {
      expect(
        () => AudioMetadata(bitRate: 0),
        throwsArgumentError,
      );

      expect(
        () => AudioMetadata(bitRate: -128000),
        throwsArgumentError,
      );
    });

    test('rejects negative file sizes', () {
      expect(
        () => AudioMetadata(fileSizeBytes: -1),
        throwsArgumentError,
      );
    });

    test('accepts zero file size as metadata', () {
      final metadata = AudioMetadata(fileSizeBytes: 0);

      expect(metadata.fileSizeBytes, 0);
      expect(metadata.fileSizeMegabytes, 0);
    });

    test('rejects negative durations', () {
      expect(
        () => AudioMetadata(
          duration: const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );
    });

    test('accepts zero duration as metadata', () {
      final metadata = AudioMetadata(
        duration: Duration.zero,
      );

      expect(metadata.durationSeconds, 0);
    });
  });

  group('Metadata serialization', () {
    test('serializes complete metadata', () {
      final json = createMetadata().toJson();

      expect(json['source'], 'microphone');
      expect(json['detectedFormat'], 'wav');
      expect(json['codec'], 'PCM');
      expect(json['sampleRate'], 44100);
      expect(json['numChannels'], 1);
      expect(json['bitsPerSample'], 16);
      expect(json['bitRate'], 705600);
      expect(json['fileSizeBytes'], 5292044);
      expect(json['durationMicroseconds'], 60000000);
      expect(json['sha256Checksum'], checksum);
    });

    test('preserves complete metadata through JSON round trip', () {
      final original = createMetadata();

      final encoded = jsonEncode(original.toJson());

      final decoded = AudioMetadata.fromJson(
        jsonDecode(encoded) as Map<String, dynamic>,
      );

      expect(decoded.toJson(), original.toJson());
    });

    test('preserves unknown metadata through JSON round trip', () {
      final original = AudioMetadata();

      final decoded = AudioMetadata.fromJson(
        jsonDecode(
          jsonEncode(original.toJson()),
        ) as Map<String, dynamic>,
      );

      expect(decoded.toJson(), original.toJson());
      expect(decoded.hasTechnicalProperties, isFalse);
    });

    test('serializes timestamps in UTC', () {
      final localTime = DateTime(
        2026,
        12,
        8,
        12,
      );

      final metadata = AudioMetadata(
        acquiredAt: localTime,
        importedAt: localTime,
        inspectedAt: localTime,
      );

      final json = metadata.toJson();

      expect(
        json['acquiredAt'],
        localTime.toUtc().toIso8601String(),
      );

      expect(
        json['importedAt'],
        localTime.toUtc().toIso8601String(),
      );

      expect(
        json['inspectedAt'],
        localTime.toUtc().toIso8601String(),
      );
    });

    test('normalizes timestamp offsets during deserialization', () {
      final metadata = AudioMetadata.fromJson({
        'acquiredAt': '2026-12-08T12:00:00-10:00',
      });

      expect(
        metadata.acquiredAt,
        DateTime.utc(2026, 12, 8, 22),
      );

      expect(metadata.acquiredAt!.isUtc, isTrue);
    });

    test('preserves microsecond duration precision', () {
      final original = AudioMetadata(
        duration: const Duration(
          seconds: 1,
          microseconds: 123456,
        ),
      );

      final decoded = AudioMetadata.fromJson(
        original.toJson(),
      );

      expect(decoded.duration, original.duration);
      expect(decoded.duration!.inMicroseconds, 1123456);
    });

    test('preserves all recognized audio formats', () {
      for (final format in AudioFormat.values) {
        final original = AudioMetadata(
          detectedFormat: format,
        );

        final decoded = AudioMetadata.fromJson(
          original.toJson(),
        );

        expect(decoded.detectedFormat, format);
      }
    });

    test('preserves all recognized audio sources', () {
      for (final source in AudioSource.values) {
        final original = AudioMetadata(source: source);

        final decoded = AudioMetadata.fromJson(
          original.toJson(),
        );

        expect(decoded.source, source);
      }
    });
  });
}
