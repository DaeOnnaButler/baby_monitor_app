import 'dart:typed_data';

class FilteredAudioChunk {
  final int sampleRate;
  final int numChannels;
  final int startFrame;

  final Float64List _samples;

  FilteredAudioChunk({
    required this.sampleRate,
    required this.numChannels,
    required this.startFrame,
    required List<double> samples,
  }) : _samples = Float64List.fromList(samples) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
        'Sample rate must be positive.',
      );
    }

    if (numChannels <= 0) {
      throw ArgumentError.value(
        numChannels,
        'numChannels',
        'Channel count must be positive.',
      );
    }

    if (startFrame < 0) {
      throw ArgumentError.value(
        startFrame,
        'startFrame',
        'Start frame cannot be negative.',
      );
    }

    if (_samples.length % numChannels != 0) {
      throw ArgumentError(
        'Samples must contain complete '
        'interleaved audio frames.',
      );
    }

    if (!_samples.every((sample) => sample.isFinite)) {
      throw ArgumentError(
        'Filtered samples must be finite.',
      );
    }
  }

  int get sampleCount => _samples.length;

  int get frameCount => sampleCount ~/ numChannels;

  int get endFrameExclusive => startFrame + frameCount;

  bool get isEmpty => _samples.isEmpty;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  double get durationSeconds => frameCount / sampleRate;

  double get startTimeSeconds => startFrame / sampleRate;

  double get endTimeSeconds => endFrameExclusive / sampleRate;

  /// Returns a defensive copy.
  Float64List get samples => Float64List.fromList(_samples);

  double sampleAt(
    int frameIndex,
    int channelIndex,
  ) {
    if (frameIndex < 0 || frameIndex >= frameCount) {
      throw RangeError.index(
        frameIndex,
        _samples,
        'frameIndex',
        null,
        frameCount,
      );
    }

    RangeError.checkValueInInterval(
      channelIndex,
      0,
      numChannels - 1,
      'channelIndex',
    );

    return _samples[frameIndex * numChannels + channelIndex];
  }

  /// Extracts one channel from interleaved audio.
  Float64List channelSamples(int channelIndex) {
    RangeError.checkValueInInterval(
      channelIndex,
      0,
      numChannels - 1,
      'channelIndex',
    );

    final output = Float64List(frameCount);

    for (var frame = 0; frame < frameCount; frame++) {
      output[frame] = _samples[frame * numChannels + channelIndex];
    }

    return output;
  }

  double get peakAbsoluteAmplitude {
    var peak = 0.0;

    for (final sample in _samples) {
      final magnitude = sample.abs();

      if (magnitude > peak) {
        peak = magnitude;
      }
    }

    return peak;
  }

  int get overRangeSampleCount {
    var count = 0;

    for (final sample in _samples) {
      if (sample.abs() > 1.0) {
        count++;
      }
    }

    return count;
  }

  bool get hasOverRangeSamples => overRangeSampleCount > 0;
}
