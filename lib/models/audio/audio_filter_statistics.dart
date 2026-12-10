import 'dart:math' as math;

class AudioFilterStatistics {
  final int sampleCount;

  final double inputPeak;
  final double outputPeak;

  final double inputRms;
  final double outputRms;

  final int inputOverRangeSampleCount;
  final int outputOverRangeSampleCount;

  AudioFilterStatistics({
    required this.sampleCount,
    required this.inputPeak,
    required this.outputPeak,
    required this.inputRms,
    required this.outputRms,
    required this.inputOverRangeSampleCount,
    required this.outputOverRangeSampleCount,
  }) {
    if (sampleCount < 0) {
      throw ArgumentError(
        'Sample count cannot be negative.',
      );
    }

    final measurements = [
      inputPeak,
      outputPeak,
      inputRms,
      outputRms,
    ];

    if (!measurements.every(
      (value) => value.isFinite && value >= 0,
    )) {
      throw ArgumentError(
        'Signal measurements must be finite '
        'and nonnegative.',
      );
    }

    if (inputOverRangeSampleCount < 0 ||
        inputOverRangeSampleCount > sampleCount ||
        outputOverRangeSampleCount < 0 ||
        outputOverRangeSampleCount > sampleCount) {
      throw ArgumentError(
        'Invalid over-range sample counts.',
      );
    }

    if (sampleCount == 0 && measurements.any((value) => value != 0)) {
      throw ArgumentError(
        'Empty audio must have zero measurements.',
      );
    }
  }

  bool get isEmpty => sampleCount == 0;

  bool get hasOutputOverRangeSamples => outputOverRangeSampleCount > 0;

  double get outputOverRangePercentage {
    if (sampleCount == 0) {
      return 0;
    }

    return 100 * outputOverRangeSampleCount / sampleCount;
  }

  double? get rmsGain {
    if (inputRms == 0) {
      return null;
    }

    return outputRms / inputRms;
  }

  double? get rmsGainDb {
    if (inputRms == 0 || outputRms == 0) {
      return null;
    }

    return 20 * (math.log(outputRms) - math.log(inputRms)) / math.ln10;
  }

  double? get rmsReductionPercentage {
    if (inputRms == 0) {
      return null;
    }

    return 100 * (1 - outputRms / inputRms);
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': 1,
      'sampleCount': sampleCount,
      'inputPeak': inputPeak,
      'outputPeak': outputPeak,
      'inputRms': inputRms,
      'outputRms': outputRms,
      'inputOverRangeSampleCount': inputOverRangeSampleCount,
      'outputOverRangeSampleCount': outputOverRangeSampleCount,
      'outputOverRangePercentage': outputOverRangePercentage,
      'rmsGain': rmsGain,
      'rmsGainDb': rmsGainDb,
      'rmsReductionPercentage': rmsReductionPercentage,
    };
  }
}

/// Accumulates measurements across consecutive
/// audio blocks without storing previous samples.
class AudioFilterStatisticsAccumulator {
  int _sampleCount = 0;

  double _inputPeak = 0;
  double _outputPeak = 0;

  double _inputScaledSquares = 0;
  double _outputScaledSquares = 0;

  int _inputOverRangeSampleCount = 0;
  int _outputOverRangeSampleCount = 0;

  int get sampleCount => _sampleCount;

  void addSample({
    required double input,
    required double output,
  }) {
    if (!input.isFinite || !output.isFinite) {
      throw ArgumentError(
        'Signal samples must be finite.',
      );
    }

    final inputMagnitude = input.abs();
    final outputMagnitude = output.abs();

    // Scaled sum of squares avoids squaring
    // very large amplitude values directly.
    if (inputMagnitude > _inputPeak) {
      final ratio = _inputPeak / inputMagnitude;

      _inputScaledSquares = 1 + _inputScaledSquares * ratio * ratio;

      _inputPeak = inputMagnitude;
    } else if (_inputPeak > 0) {
      final ratio = inputMagnitude / _inputPeak;

      _inputScaledSquares += ratio * ratio;
    }

    if (outputMagnitude > _outputPeak) {
      final ratio = _outputPeak / outputMagnitude;

      _outputScaledSquares = 1 + _outputScaledSquares * ratio * ratio;

      _outputPeak = outputMagnitude;
    } else if (_outputPeak > 0) {
      final ratio = outputMagnitude / _outputPeak;

      _outputScaledSquares += ratio * ratio;
    }

    if (inputMagnitude > 1.0) {
      _inputOverRangeSampleCount++;
    }

    if (outputMagnitude > 1.0) {
      _outputOverRangeSampleCount++;
    }

    _sampleCount++;
  }

  void addBlock({
    required List<double> input,
    required List<double> output,
  }) {
    if (input.length != output.length) {
      throw ArgumentError(
        'Input and output blocks must have '
        'equal sample counts.',
      );
    }

    if (!input.every((value) => value.isFinite) ||
        !output.every((value) => value.isFinite)) {
      throw ArgumentError(
        'Signal samples must be finite.',
      );
    }

    for (var i = 0; i < input.length; i++) {
      addSample(
        input: input[i],
        output: output[i],
      );
    }
  }

  AudioFilterStatistics build() {
    final inputRms = _sampleCount == 0
        ? 0.0
        : _inputPeak *
            math.sqrt(
              _inputScaledSquares / _sampleCount,
            );

    final outputRms = _sampleCount == 0
        ? 0.0
        : _outputPeak *
            math.sqrt(
              _outputScaledSquares / _sampleCount,
            );

    return AudioFilterStatistics(
      sampleCount: _sampleCount,
      inputPeak: _inputPeak,
      outputPeak: _outputPeak,
      inputRms: inputRms,
      outputRms: outputRms,
      inputOverRangeSampleCount: _inputOverRangeSampleCount,
      outputOverRangeSampleCount: _outputOverRangeSampleCount,
    );
  }

  void reset() {
    _sampleCount = 0;

    _inputPeak = 0;
    _outputPeak = 0;

    _inputScaledSquares = 0;
    _outputScaledSquares = 0;

    _inputOverRangeSampleCount = 0;
    _outputOverRangeSampleCount = 0;
  }
}
