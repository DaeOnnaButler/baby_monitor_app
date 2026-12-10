import 'dart:typed_data';

import '../../../models/audio/biquad_coefficients.dart';

/// Stateful second-order digital filter.
///
/// Uses the transposed direct form II structure.
///
/// Each audio channel must have its own filter
/// instance to prevent mixing channel states.
class BiquadFilter {
  final BiquadCoefficients coefficients;

  double _state1 = 0;
  double _state2 = 0;

  int _processedSampleCount = 0;

  BiquadFilter({
    required this.coefficients,
  });

  int get processedSampleCount => _processedSampleCount;

  bool get hasProcessedSamples => _processedSampleCount > 0;

  bool get isStable => coefficients.isStable;

  /// Processes one sample while preserving
  /// the filter's internal state.
  double processSample(double input) {
    if (!input.isFinite) {
      throw ArgumentError.value(
        input,
        'input',
        'Audio samples must be finite.',
      );
    }

    final output = coefficients.b0 * input + _state1;

    final nextState1 =
        coefficients.b1 * input - coefficients.a1 * output + _state2;

    final nextState2 = coefficients.b2 * input - coefficients.a2 * output;

    if (!output.isFinite || !nextState1.isFinite || !nextState2.isFinite) {
      throw StateError(
        'Nonfinite values encountered '
        'during audio filtering.',
      );
    }

    _state1 = nextState1;
    _state2 = nextState2;

    _processedSampleCount++;

    return output;
  }

  /// Processes a block of samples without
  /// modifying the original input.
  ///
  /// Internal state is preserved between blocks.
  Float64List processBlock(
    List<double> samples,
  ) {
    if (!samples.every(
      (sample) => sample.isFinite,
    )) {
      throw ArgumentError(
        'Audio samples must be finite.',
      );
    }

    final output = Float64List(samples.length);

    for (var i = 0; i < samples.length; i++) {
      output[i] = processSample(samples[i]);
    }

    return output;
  }

  /// Clears the filter's processing history.
  void reset() {
    _state1 = 0;
    _state2 = 0;
    _processedSampleCount = 0;
  }

  /// Creates an independent filter using the
  /// same coefficients and a fresh internal state.
  BiquadFilter freshInstance() {
    return BiquadFilter(
      coefficients: coefficients,
    );
  }
}
