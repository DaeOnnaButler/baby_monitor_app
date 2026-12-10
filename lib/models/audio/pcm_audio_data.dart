import 'dart:typed_data';

import 'wav_file_info.dart';

/// A bounded block of normalized PCM audio samples.
///
/// Samples are stored in interleaved channel order.
///
/// Mono:
/// [M0, M1, M2, ...]
///
/// Stereo:
/// [L0, R0, L1, R1, ...]
///
/// Sample amplitudes are normalized to [-1.0, 1.0].
class PcmAudioData {
  final WavFileInfo fileInfo;

  final int startFrame;

  final Float64List _samples;

  PcmAudioData({
    required this.fileInfo,
    required this.startFrame,
    required Float64List samples,
  }) : _samples = Float64List.fromList(samples) {
    if (startFrame < 0 || startFrame > fileInfo.sampleFrameCount) {
      throw ArgumentError(
        'Invalid starting frame.',
      );
    }

    if (_samples.length % fileInfo.numChannels != 0) {
      throw ArgumentError(
        'Samples contain incomplete audio frames.',
      );
    }

    if (startFrame + frameCount > fileInfo.sampleFrameCount) {
      throw ArgumentError(
        'Decoded samples exceed the original audio.',
      );
    }

    for (final sample in _samples) {
      if (!sample.isFinite || sample < -1.0 || sample > 1.0) {
        throw ArgumentError(
          'PCM samples must be finite and normalized.',
        );
      }
    }
  }

  int get sampleRate => fileInfo.sampleRate;

  int get numChannels => fileInfo.numChannels;

  int get bitsPerSample => fileInfo.bitsPerSample;

  int get sampleCount => _samples.length;

  int get frameCount => sampleCount ~/ numChannels;

  int get endFrameExclusive => startFrame + frameCount;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  bool get isEmpty => _samples.isEmpty;

  bool get hasSamples => _samples.isNotEmpty;

  double get durationSeconds => frameCount / sampleRate;

  double get startTimeSeconds => startFrame / sampleRate;

  double get endTimeSeconds => endFrameExclusive / sampleRate;

  double get nyquistFrequency => sampleRate / 2;

  Duration get duration => Duration(
        microseconds:
            (durationSeconds * Duration.microsecondsPerSecond).round(),
      );

  /// Returns a defensive copy of the interleaved samples.
  Float64List get samples => Float64List.fromList(_samples);

  /// Reads a sample using a frame index relative to
  /// this decoded block.
  double sampleAt({
    required int frame,
    required int channel,
  }) {
    if (frame < 0 || frame >= frameCount) {
      throw RangeError(
        'Frame index is outside the decoded block.',
      );
    }

    if (channel < 0 || channel >= numChannels) {
      throw RangeError(
        'Invalid audio channel.',
      );
    }

    return _samples[frame * numChannels + channel];
  }

  /// Extracts one channel without modifying the
  /// original interleaved samples.
  Float64List channelSamples(int channel) {
    if (channel < 0 || channel >= numChannels) {
      throw RangeError(
        'Invalid audio channel.',
      );
    }

    final result = Float64List(frameCount);

    for (var frame = 0; frame < frameCount; frame++) {
      result[frame] = _samples[frame * numChannels + channel];
    }

    return result;
  }
}
