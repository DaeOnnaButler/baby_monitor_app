import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';

void main() {
  const standard = AudioCaptureConfig.standard;
  const research = AudioCaptureConfig.research;

  group('Standard audio capture', () {
    test('uses standard recording mode', () {
      expect(standard.mode, AudioCaptureMode.standard);
      expect(standard.isResearchMode, isFalse);
    });

    test('uses AAC encoding in an M4A container', () {
      expect(standard.format, AudioFormat.m4a);
      expect(standard.encoder, AudioEncoder.aacLc);
      expect(standard.fileExtension, 'm4a');
    });

    test('requests 44100 Hz mono recording', () {
      expect(standard.sampleRate, 44100);
      expect(standard.numChannels, 1);
    });

    test('requests 128 kbps compressed recording', () {
      expect(standard.bitRate, 128000);
      expect(standard.bitsPerSample, isNull);
    });

    test('does not request lossless recording', () {
      expect(standard.requestsLosslessCapture, isFalse);
    });

    test('provides the correct display label', () {
      expect(standard.label, 'Standard recording');
    });

    test('creates the correct RecordConfig', () {
      final config = standard.toRecordConfig();

      expect(config.encoder, AudioEncoder.aacLc);
      expect(config.sampleRate, 44100);
      expect(config.numChannels, 1);
      expect(config.bitRate, 128000);
    });
  });

  group('Research audio capture', () {
    test('uses research recording mode', () {
      expect(research.mode, AudioCaptureMode.research);
      expect(research.isResearchMode, isTrue);
    });

    test('uses WAV encoding', () {
      expect(research.format, AudioFormat.wav);
      expect(research.encoder, AudioEncoder.wav);
      expect(research.fileExtension, 'wav');
    });

    test('requests 44100 Hz mono recording', () {
      expect(research.sampleRate, 44100);
      expect(research.numChannels, 1);
    });

    test('requests 16-bit PCM recording', () {
      expect(research.bitsPerSample, 16);
      expect(research.bitRate, isNull);
    });

    test('requests lossless recording', () {
      expect(research.requestsLosslessCapture, isTrue);
    });

    test('provides the correct display label', () {
      expect(research.label, 'Research recording');
    });

    test('creates the correct RecordConfig', () {
      final config = research.toRecordConfig();

      expect(config.encoder, AudioEncoder.wav);
      expect(config.sampleRate, 44100);
      expect(config.numChannels, 1);
    });
  });

  group('Requested audio processing settings', () {
    test('standard mode disables automatic processing', () {
      final config = standard.toRecordConfig();

      expect(config.autoGain, isFalse);
      expect(config.echoCancel, isFalse);
      expect(config.noiseSuppress, isFalse);
    });

    test('research mode disables automatic processing', () {
      final config = research.toRecordConfig();

      expect(config.autoGain, isFalse);
      expect(config.echoCancel, isFalse);
      expect(config.noiseSuppress, isFalse);
    });
  });

  group('Audio storage estimation', () {
    test('estimates standard bytes per second', () {
      expect(standard.estimatedBytesPerSecond, 16000);
    });

    test('estimates research bytes per second', () {
      expect(research.estimatedBytesPerSecond, 88200);
    });

    test('estimates one minute of standard audio', () {
      expect(
        standard.estimateFileSize(
          const Duration(minutes: 1),
        ),
        960000,
      );
    });

    test('estimates one minute of research audio', () {
      expect(
        research.estimateFileSize(
          const Duration(minutes: 1),
        ),
        5292000,
      );
    });

    test('estimates one hour of standard audio', () {
      expect(
        standard.estimateFileSize(
          const Duration(hours: 1),
        ),
        57600000,
      );
    });

    test('estimates one hour of research audio', () {
      expect(
        research.estimateFileSize(
          const Duration(hours: 1),
        ),
        317520000,
      );
    });

    test('handles fractional-second durations', () {
      expect(
        research.estimateFileSize(
          const Duration(milliseconds: 500),
        ),
        44100,
      );
    });

    test('handles zero-duration recordings', () {
      expect(standard.estimateFileSize(Duration.zero), 0);
      expect(research.estimateFileSize(Duration.zero), 0);
    });

    test('rejects negative recording durations', () {
      expect(
        () => research.estimateFileSize(
          const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );

      expect(
        () => standard.estimateFileSize(
          const Duration(seconds: -1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Audio capture configuration serialization', () {
    test('serializes standard recording settings', () {
      final json = standard.toJson();

      expect(json['mode'], 'standard');
      expect(json['format'], 'm4a');
      expect(json['sampleRate'], 44100);
      expect(json['numChannels'], 1);
      expect(json['bitRate'], 128000);
      expect(json['bitsPerSample'], isNull);
      expect(json['autoGain'], isFalse);
      expect(json['echoCancel'], isFalse);
      expect(json['noiseSuppress'], isFalse);
    });

    test('serializes research recording settings', () {
      final json = research.toJson();

      expect(json['mode'], 'research');
      expect(json['format'], 'wav');
      expect(json['sampleRate'], 44100);
      expect(json['numChannels'], 1);
      expect(json['bitRate'], isNull);
      expect(json['bitsPerSample'], 16);
      expect(json['autoGain'], isFalse);
      expect(json['echoCancel'], isFalse);
      expect(json['noiseSuppress'], isFalse);
    });
  });
}
