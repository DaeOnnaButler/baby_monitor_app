import 'package:record/record.dart';

import 'audio_format.dart';

enum AudioCaptureMode {
  standard,
  research,
}

class AudioCaptureConfig {
  final AudioCaptureMode mode;
  final AudioFormat format;
  final int sampleRate;
  final int numChannels;
  final int? bitRate;
  final int? bitsPerSample;

  final bool autoGain;
  final bool echoCancel;
  final bool noiseSuppress;

  const AudioCaptureConfig._({
    required this.mode,
    required this.format,
    required this.sampleRate,
    required this.numChannels,
    required this.bitRate,
    required this.bitsPerSample,
    required this.autoGain,
    required this.echoCancel,
    required this.noiseSuppress,
  });

  static const standard = AudioCaptureConfig._(
    mode: AudioCaptureMode.standard,
    format: AudioFormat.m4a,
    sampleRate: 44100,
    numChannels: 1,
    bitRate: 128000,
    bitsPerSample: null,
    autoGain: false,
    echoCancel: false,
    noiseSuppress: false,
  );

  static const research = AudioCaptureConfig._(
    mode: AudioCaptureMode.research,
    format: AudioFormat.wav,
    sampleRate: 44100,
    numChannels: 1,
    bitRate: null,
    bitsPerSample: 16,
    autoGain: false,
    echoCancel: false,
    noiseSuppress: false,
  );

  bool get isResearchMode => mode == AudioCaptureMode.research;

  bool get requestsLosslessCapture =>
      format == AudioFormat.wav && bitsPerSample == 16;

  String get label => switch (mode) {
        AudioCaptureMode.standard => 'Standard recording',
        AudioCaptureMode.research => 'Research recording',
      };

  String get fileExtension => format.fileExtension!;

  AudioEncoder get encoder => switch (mode) {
        AudioCaptureMode.standard => AudioEncoder.aacLc,
        AudioCaptureMode.research => AudioEncoder.wav,
      };

  RecordConfig toRecordConfig() {
    return RecordConfig(
      encoder: encoder,
      sampleRate: sampleRate,
      numChannels: numChannels,
      bitRate: bitRate ?? 128000,
      autoGain: autoGain,
      echoCancel: echoCancel,
      noiseSuppress: noiseSuppress,
    );
  }

  int? get estimatedBytesPerSecond {
    if (requestsLosslessCapture) {
      return sampleRate * numChannels * bitsPerSample! ~/ 8;
    }

    if (bitRate != null) {
      return bitRate! ~/ 8;
    }

    return null;
  }

  int? estimateFileSize(Duration duration) {
    if (duration.isNegative) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Duration cannot be negative.',
      );
    }

    final bytesPerSecond = estimatedBytesPerSecond;

    if (bytesPerSecond == null) {
      return null;
    }

    return bytesPerSecond *
        duration.inMicroseconds ~/
        Duration.microsecondsPerSecond;
  }

  Map<String, dynamic> toJson() {
    return {
      'mode': mode.name,
      'format': format.name,
      'sampleRate': sampleRate,
      'numChannels': numChannels,
      'bitRate': bitRate,
      'bitsPerSample': bitsPerSample,
      'autoGain': autoGain,
      'echoCancel': echoCancel,
      'noiseSuppress': noiseSuppress,
    };
  }
}
