import '../../core/audio/dsp/fft.dart';
import 'audio_window_type.dart';

class StftConfig {
  final int fftSize;
  final int windowSize;
  final int hopSize;
  final AudioWindowType windowType;
  final AudioWindowConvention windowConvention;

  StftConfig({
    this.fftSize = 4096,
    this.windowSize = 4096,
    this.hopSize = 1024,
    this.windowType = AudioWindowType.hann,
    this.windowConvention = AudioWindowConvention.periodic,
  }) {
    if (!FastFourierTransform.isPowerOfTwo(fftSize) ||
        fftSize > FastFourierTransform.maximumTransformSize) {
      throw ArgumentError.value(fftSize, 'fftSize');
    }

    if (windowSize < 2 || windowSize > fftSize) {
      throw ArgumentError.value(
        windowSize,
        'windowSize',
      );
    }

    if (hopSize <= 0 || hopSize > windowSize) {
      throw ArgumentError.value(hopSize, 'hopSize');
    }
  }

  int get overlapSamples => windowSize - hopSize;

  double get overlapFraction => overlapSamples / windowSize;

  double get overlapPercentage => overlapFraction * 100;

  int get frequencyBinCount => fftSize ~/ 2 + 1;

  bool get usesZeroPadding => fftSize > windowSize;

  double frequencyResolution(int sampleRate) {
    _validateSampleRate(sampleRate);
    return sampleRate / fftSize;
  }

  double windowDurationSeconds(int sampleRate) {
    _validateSampleRate(sampleRate);
    return windowSize / sampleRate;
  }

  double hopDurationSeconds(int sampleRate) {
    _validateSampleRate(sampleRate);
    return hopSize / sampleRate;
  }

  void _validateSampleRate(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }
  }

  Map<String, Object> toJson() {
    return {
      'fftSize': fftSize,
      'windowSize': windowSize,
      'hopSize': hopSize,
      'windowType': windowType.name,
      'windowConvention': windowConvention.name,
    };
  }
}
