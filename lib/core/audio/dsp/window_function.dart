import 'dart:math' as math;
import 'dart:typed_data';

import '../../../models/audio/audio_window_type.dart';

class WindowFunction {
  const WindowFunction();

  static const int maximumWindowSize = 1048576;

  Float64List generate({
    required int length,
    AudioWindowType type = AudioWindowType.hann,
    AudioWindowConvention convention = AudioWindowConvention.periodic,
  }) {
    if (length <= 0 || length > maximumWindowSize) {
      throw ArgumentError.value(length, 'length');
    }

    if (length == 1) {
      return Float64List.fromList([1.0]);
    }

    final coefficients = Float64List(length);

    final denominator =
        convention == AudioWindowConvention.periodic ? length : length - 1;

    for (var i = 0; i < length; i++) {
      final angle = 2 * math.pi * i / denominator;

      double coefficient;

      switch (type) {
        case AudioWindowType.rectangular:
          coefficient = 1.0;
          break;

        case AudioWindowType.hann:
          coefficient = 0.5 - 0.5 * math.cos(angle);
          break;

        case AudioWindowType.hamming:
          coefficient = 0.54 - 0.46 * math.cos(angle);
          break;

        case AudioWindowType.blackman:
          coefficient =
              0.42 - 0.5 * math.cos(angle) + 0.08 * math.cos(2 * angle);
          break;
      }

      coefficients[i] = coefficient.clamp(0.0, 1.0).toDouble();
    }

    return coefficients;
  }

  Float64List apply(
    List<double> samples, {
    AudioWindowType type = AudioWindowType.hann,
    AudioWindowConvention convention = AudioWindowConvention.periodic,
  }) {
    final coefficients = generate(
      length: samples.length,
      type: type,
      convention: convention,
    );

    return applyCoefficients(samples, coefficients);
  }

  Float64List applyCoefficients(
    List<double> samples,
    List<double> coefficients,
  ) {
    if (samples.isEmpty ||
        samples.length != coefficients.length ||
        samples.length > maximumWindowSize) {
      throw ArgumentError(
        'Samples and coefficients must have '
        'equal, supported, nonzero lengths.',
      );
    }

    final output = Float64List(samples.length);

    for (var i = 0; i < samples.length; i++) {
      if (!samples[i].isFinite || !coefficients[i].isFinite) {
        throw ArgumentError(
          'Samples and coefficients must be finite.',
        );
      }

      output[i] = samples[i] * coefficients[i];

      if (!output[i].isFinite) {
        throw ArgumentError(
          'Windowed sample is not finite.',
        );
      }
    }

    return output;
  }

  /// Mean window coefficient.
  ///
  /// Used for amplitude normalization.
  double coherentGain(List<double> coefficients) {
    _validateCoefficients(coefficients);

    var sum = 0.0;

    for (final value in coefficients) {
      sum += value;
    }

    return sum / coefficients.length;
  }

  /// Mean squared window coefficient.
  ///
  /// Used for power normalization.
  double powerGain(List<double> coefficients) {
    _validateCoefficients(coefficients);

    var sum = 0.0;

    for (final value in coefficients) {
      sum += value * value;
    }

    return sum / coefficients.length;
  }

  /// Equivalent noise bandwidth in FFT bins.
  double equivalentNoiseBandwidth(
    List<double> coefficients,
  ) {
    final gain = coherentGain(coefficients);

    if (gain.abs() <= 1e-15) {
      throw ArgumentError(
        'Window has zero coherent gain.',
      );
    }

    return powerGain(coefficients) / (gain * gain);
  }

  void _validateCoefficients(
    List<double> coefficients,
  ) {
    if (coefficients.isEmpty ||
        coefficients.length > maximumWindowSize ||
        coefficients.any(
          (value) => !value.isFinite || value < 0.0 || value > 1.0,
        )) {
      throw ArgumentError(
        'Window coefficients must be finite '
        'values between zero and one.',
      );
    }
  }
}
