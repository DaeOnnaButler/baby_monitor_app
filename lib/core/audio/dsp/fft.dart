import 'dart:math' as math;
import 'dart:typed_data';

import '../../../models/audio/fft_result.dart';

/// Radix-2 Cooley-Tukey Fast Fourier Transform.
///
/// Forward transform is unnormalized.
/// Inverse transform applies 1/N normalization.
class FastFourierTransform {
  const FastFourierTransform();

  static const int maximumTransformSize = 1048576;

  static bool isPowerOfTwo(int value) {
    return value > 0 && (value & (value - 1)) == 0;
  }

  static int nextPowerOfTwo(int value) {
    if (value <= 0 || value > maximumTransformSize) {
      throw ArgumentError.value(value, 'value');
    }

    var result = 1;

    while (result < value) {
      result <<= 1;
    }

    return result;
  }

  FftResult forward(
    List<double> samples, {
    int? fftSize,
  }) {
    if (samples.isEmpty) {
      throw ArgumentError(
        'Input samples cannot be empty.',
      );
    }

    final size = fftSize ?? nextPowerOfTwo(samples.length);

    _validateSize(size);

    if (size < samples.length) {
      throw ArgumentError(
        'FFT size cannot be smaller than input.',
      );
    }

    final real = Float64List(size);
    final imaginary = Float64List(size);

    for (var i = 0; i < samples.length; i++) {
      final value = samples[i];

      if (!value.isFinite) {
        throw ArgumentError(
          'Input samples must be finite.',
        );
      }

      real[i] = value;
    }

    _transform(
      real,
      imaginary,
      inverse: false,
    );

    return FftResult(
      real: real,
      imaginary: imaginary,
    );
  }

  FftResult inverse(FftResult spectrum) {
    _validateSize(spectrum.length);

    final real = spectrum.real;
    final imaginary = spectrum.imaginary;

    _transform(
      real,
      imaginary,
      inverse: true,
    );

    return FftResult(
      real: real,
      imaginary: imaginary,
    );
  }

  void _validateSize(int size) {
    if (!isPowerOfTwo(size) || size > maximumTransformSize) {
      throw ArgumentError.value(
        size,
        'fftSize',
        'FFT size must be a supported power of two.',
      );
    }
  }

  void _transform(
    Float64List real,
    Float64List imaginary, {
    required bool inverse,
  }) {
    final n = real.length;

    // Bit-reversal permutation.
    var j = 0;

    for (var i = 1; i < n; i++) {
      var bit = n >> 1;

      while ((j & bit) != 0) {
        j ^= bit;
        bit >>= 1;
      }

      j ^= bit;

      if (i < j) {
        final tempReal = real[i];
        real[i] = real[j];
        real[j] = tempReal;

        final tempImaginary = imaginary[i];
        imaginary[i] = imaginary[j];
        imaginary[j] = tempImaginary;
      }
    }

    // Iterative butterfly stages.
    for (var size = 2; size <= n; size <<= 1) {
      final angle = (inverse ? 2.0 : -2.0) * math.pi / size;

      final stepReal = math.cos(angle);
      final stepImaginary = math.sin(angle);

      final half = size ~/ 2;

      for (var start = 0; start < n; start += size) {
        var twiddleReal = 1.0;
        var twiddleImaginary = 0.0;

        for (var k = 0; k < half; k++) {
          final even = start + k;
          final odd = even + half;

          final oddReal =
              real[odd] * twiddleReal - imaginary[odd] * twiddleImaginary;

          final oddImaginary =
              real[odd] * twiddleImaginary + imaginary[odd] * twiddleReal;

          real[odd] = real[even] - oddReal;
          imaginary[odd] = imaginary[even] - oddImaginary;

          real[even] += oddReal;
          imaginary[even] += oddImaginary;

          final nextReal =
              twiddleReal * stepReal - twiddleImaginary * stepImaginary;

          twiddleImaginary =
              twiddleReal * stepImaginary + twiddleImaginary * stepReal;

          twiddleReal = nextReal;
        }
      }
    }

    if (inverse) {
      for (var i = 0; i < n; i++) {
        real[i] /= n;
        imaginary[i] /= n;
      }
    }
  }
}
