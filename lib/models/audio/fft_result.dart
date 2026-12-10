import 'dart:math' as math;
import 'dart:typed_data';

/// Complex frequency-domain representation of a signal.
class FftResult {
  final Float64List _real;
  final Float64List _imaginary;

  FftResult({
    required Float64List real,
    required Float64List imaginary,
  })  : _real = Float64List.fromList(real),
        _imaginary = Float64List.fromList(imaginary) {
    if (_real.isEmpty || _real.length != _imaginary.length) {
      throw ArgumentError(
        'FFT components must have equal, nonzero lengths.',
      );
    }

    if (_real.any((value) => !value.isFinite) ||
        _imaginary.any((value) => !value.isFinite)) {
      throw ArgumentError(
        'FFT components must contain finite values.',
      );
    }
  }

  int get length => _real.length;

  int get positiveFrequencyBinCount => length ~/ 2 + 1;

  Float64List get real => Float64List.fromList(_real);

  Float64List get imaginary => Float64List.fromList(_imaginary);

  double realAt(int index) => _real[index];

  double imaginaryAt(int index) => _imaginary[index];

  double magnitudeAt(int index) {
    final r = _real[index];
    final i = _imaginary[index];

    return math.sqrt(r * r + i * i);
  }

  double magnitudeSquaredAt(int index) {
    final r = _real[index];
    final i = _imaginary[index];

    return r * r + i * i;
  }

  double phaseAt(int index) {
    return math.atan2(
      _imaginary[index],
      _real[index],
    );
  }

  double frequencyResolution(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    return sampleRate / length;
  }

  double frequencyAt(
    int index, {
    required int sampleRate,
  }) {
    if (index < 0 || index >= positiveFrequencyBinCount) {
      throw RangeError.index(
        index,
        List.filled(positiveFrequencyBinCount, 0),
      );
    }

    return index * frequencyResolution(sampleRate);
  }
}
