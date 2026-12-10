import 'dart:math' as math;

import '../../../models/audio/signal_comparison_metrics.dart';

/// Accumulates comparison statistics for aligned,
/// normalized PCM samples without retaining audio.
class SignalComparisonAccumulator {
  int _sampleCount = 0;

  double _originalMean = 0;
  double _processedMean = 0;

  double _originalM2 = 0;
  double _processedM2 = 0;
  double _coMoment = 0;

  double _originalSumSquares = 0;
  double _processedSumSquares = 0;
  double _crossProductSum = 0;

  double _residualSumSquares = 0;
  double _absoluteErrorSum = 0;

  double _originalPeak = 0;
  double _processedPeak = 0;
  double _maximumAbsoluteDifference = 0;

  int get sampleCount => _sampleCount;

  bool get hasSamples => _sampleCount > 0;

  static void _validateSample(
    double sample,
    String fieldName,
  ) {
    if (!sample.isFinite || sample < -1.0 || sample > 1.0) {
      throw ArgumentError.value(
        sample,
        fieldName,
        'Expected a normalized PCM sample.',
      );
    }
  }

  /// Adds one aligned original/processed sample pair.
  void addSample({
    required double original,
    required double processed,
  }) {
    _validateSample(original, 'original');
    _validateSample(processed, 'processed');

    _addValidatedSample(
      original,
      processed,
    );
  }

  void _addValidatedSample(
    double original,
    double processed,
  ) {
    _sampleCount++;

    final originalDelta = original - _originalMean;

    final processedDelta = processed - _processedMean;

    _originalMean += originalDelta / _sampleCount;

    _processedMean += processedDelta / _sampleCount;

    // Welford variance accumulation.
    _originalM2 += originalDelta * (original - _originalMean);

    _processedM2 += processedDelta * (processed - _processedMean);

    // Online centered covariance.
    _coMoment += originalDelta * (processed - _processedMean);

    _originalSumSquares += original * original;

    _processedSumSquares += processed * processed;

    _crossProductSum += original * processed;

    final residual = original - processed;

    final absoluteDifference = residual.abs();

    _residualSumSquares += residual * residual;

    _absoluteErrorSum += absoluteDifference;

    _originalPeak = math.max(
      _originalPeak,
      original.abs(),
    );

    _processedPeak = math.max(
      _processedPeak,
      processed.abs(),
    );

    _maximumAbsoluteDifference = math.max(
      _maximumAbsoluteDifference,
      absoluteDifference,
    );
  }

  /// Adds a block of aligned sample pairs.
  ///
  /// The entire block is validated before
  /// changing the accumulated statistics.
  void addBlock({
    required List<double> original,
    required List<double> processed,
  }) {
    if (original.length != processed.length) {
      throw ArgumentError(
        'Original and processed blocks must '
        'have equal sample counts.',
      );
    }

    for (var i = 0; i < original.length; i++) {
      _validateSample(
        original[i],
        'original[$i]',
      );

      _validateSample(
        processed[i],
        'processed[$i]',
      );
    }

    for (var i = 0; i < original.length; i++) {
      _addValidatedSample(
        original[i],
        processed[i],
      );
    }
  }

  double? _pearsonCorrelation() {
    if (_sampleCount < 2 || _originalM2 <= 0 || _processedM2 <= 0) {
      return null;
    }

    final denominator = math.sqrt(_originalM2) * math.sqrt(_processedM2);

    if (denominator <= 0 || !denominator.isFinite) {
      return null;
    }

    return (_coMoment / denominator).clamp(-1.0, 1.0).toDouble();
  }

  double? _cosineSimilarity() {
    if (_originalSumSquares <= 0 || _processedSumSquares <= 0) {
      return null;
    }

    final denominator =
        math.sqrt(_originalSumSquares) * math.sqrt(_processedSumSquares);

    if (denominator <= 0 || !denominator.isFinite) {
      return null;
    }

    return (_crossProductSum / denominator).clamp(-1.0, 1.0).toDouble();
  }

  /// Returns an immutable snapshot of the
  /// accumulated comparison measurements.
  SignalComparisonMetrics build() {
    if (_sampleCount == 0) {
      return SignalComparisonMetrics(
        sampleCount: 0,
        originalMean: 0,
        processedMean: 0,
        originalRms: 0,
        processedRms: 0,
        originalPeak: 0,
        processedPeak: 0,
        residualRms: 0,
        meanAbsoluteError: 0,
        maximumAbsoluteDifference: 0,
        pearsonCorrelation: null,
        cosineSimilarity: null,
      );
    }

    return SignalComparisonMetrics(
      sampleCount: _sampleCount,
      originalMean: _originalMean,
      processedMean: _processedMean,
      originalRms: math.sqrt(
        _originalSumSquares / _sampleCount,
      ),
      processedRms: math.sqrt(
        _processedSumSquares / _sampleCount,
      ),
      originalPeak: _originalPeak,
      processedPeak: _processedPeak,
      residualRms: math.sqrt(
        _residualSumSquares / _sampleCount,
      ),
      meanAbsoluteError: _absoluteErrorSum / _sampleCount,
      maximumAbsoluteDifference: _maximumAbsoluteDifference,
      pearsonCorrelation: _pearsonCorrelation(),
      cosineSimilarity: _cosineSimilarity(),
    );
  }

  void reset() {
    _sampleCount = 0;

    _originalMean = 0;
    _processedMean = 0;

    _originalM2 = 0;
    _processedM2 = 0;
    _coMoment = 0;

    _originalSumSquares = 0;
    _processedSumSquares = 0;
    _crossProductSum = 0;

    _residualSumSquares = 0;
    _absoluteErrorSum = 0;

    _originalPeak = 0;
    _processedPeak = 0;
    _maximumAbsoluteDifference = 0;
  }
}
