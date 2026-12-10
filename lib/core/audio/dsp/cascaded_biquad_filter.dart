import 'dart:math' as math;
import 'dart:typed_data';

import '../../../models/audio/biquad_coefficients.dart';
import '../../../models/audio/filter_pipeline_config.dart';

import 'biquad_filter.dart';
import 'biquad_filter_designer.dart';

/// Processes audio through an ordered cascade
/// of independent second-order filter sections.
///
/// Internal state is preserved between samples
/// and between consecutive processing blocks.
///
/// Each audio channel requires its own instance.
class CascadedBiquadFilter {
  final int sampleRate;

  final List<BiquadCoefficients> coefficients;

  final List<BiquadFilter> _sections;

  int _processedSampleCount = 0;

  bool _hasFailed = false;

  CascadedBiquadFilter({
    required this.sampleRate,
    required List<BiquadCoefficients> coefficients,
  })  : coefficients = List.unmodifiable(coefficients),
        _sections = coefficients
            .map(
              (section) => BiquadFilter(
                coefficients: section,
              ),
            )
            .toList(growable: false) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
        'Sample rate must be positive.',
      );
    }

    if (this.coefficients.length > FilterPipelineConfig.maximumFilterCount) {
      throw ArgumentError(
        'Too many filter sections.',
      );
    }
  }

  /// Builds a cascade from an ordered pipeline
  /// configuration.
  factory CascadedBiquadFilter.fromConfig({
    required FilterPipelineConfig config,
    required int sampleRate,
    BiquadFilterDesigner designer = const BiquadFilterDesigner(),
  }) {
    config.validateForSampleRate(sampleRate);

    final coefficients = config.filters
        .map(
          (filter) => designer.design(
            config: filter,
            sampleRate: sampleRate,
          ),
        )
        .toList();

    return CascadedBiquadFilter(
      sampleRate: sampleRate,
      coefficients: coefficients,
    );
  }

  int get sectionCount => _sections.length;

  int get nominalFilterOrder => sectionCount * 2;

  int get processedSampleCount => _processedSampleCount;

  bool get hasProcessedSamples => _processedSampleCount > 0;

  bool get hasFailed => _hasFailed;

  bool get isIdentity => coefficients.every(
        (section) => section.isIdentity,
      );

  bool get isStable => coefficients.every(
        (section) => section.isStable,
      );

  double get maximumPoleRadius {
    var maximum = 0.0;

    for (final section in coefficients) {
      maximum = math.max(
        maximum,
        section.poleRadius,
      );
    }

    return maximum;
  }

  /// Processes one sample through every section
  /// in the configured order.
  double processSample(double input) {
    if (_hasFailed) {
      throw StateError(
        'The filter pipeline must be reset '
        'after a processing failure.',
      );
    }

    if (!input.isFinite) {
      throw ArgumentError.value(
        input,
        'input',
        'Audio samples must be finite.',
      );
    }

    var output = input;

    try {
      for (final section in _sections) {
        output = section.processSample(output);
      }

      if (!output.isFinite) {
        throw StateError(
          'Nonfinite cascade output.',
        );
      }
    } catch (_) {
      _hasFailed = true;
      rethrow;
    }

    _processedSampleCount++;

    return output;
  }

  /// Processes an audio block without modifying
  /// the original samples.
  ///
  /// Filter state remains available for the
  /// next consecutive block.
  Float64List processBlock(
    List<double> samples,
  ) {
    if (_hasFailed) {
      throw StateError(
        'The filter pipeline must be reset '
        'after a processing failure.',
      );
    }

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

  void _validateFrequency(double frequencyHz) {
    if (!frequencyHz.isFinite ||
        frequencyHz < 0 ||
        frequencyHz > sampleRate / 2.0) {
      throw ArgumentError.value(
        frequencyHz,
        'frequencyHz',
        'Frequency must be between zero '
            'and Nyquist.',
      );
    }
  }

  /// Calculates the combined theoretical
  /// amplitude response of all sections.
  double magnitudeAt(double frequencyHz) {
    _validateFrequency(frequencyHz);

    var magnitude = 1.0;

    for (final section in coefficients) {
      magnitude *= section.magnitudeAt(
        frequencyHz: frequencyHz,
        sampleRate: sampleRate,
      );

      if (!magnitude.isFinite) {
        throw StateError(
          'Nonfinite cascade frequency response.',
        );
      }
    }

    return magnitude;
  }

  /// Calculates the combined gain in decibels.
  ///
  /// Individual section gains are accumulated
  /// before applying the final display floor.
  double magnitudeDbAt(
    double frequencyHz, {
    double floorDb = -160,
  }) {
    _validateFrequency(frequencyHz);

    if (!floorDb.isFinite || floorDb >= 0) {
      throw ArgumentError.value(
        floorDb,
        'floorDb',
      );
    }

    var totalDb = 0.0;

    for (final section in coefficients) {
      final magnitude = section.magnitudeAt(
        frequencyHz: frequencyHz,
        sampleRate: sampleRate,
      );

      if (magnitude == 0) {
        return floorDb;
      }

      totalDb += 20 * math.log(magnitude) / math.ln10;
    }

    return math.max(floorDb, totalDb);
  }

  /// Resets all filter sections and processing
  /// counters.
  void reset() {
    for (final section in _sections) {
      section.reset();
    }

    _processedSampleCount = 0;
    _hasFailed = false;
  }

  /// Creates an independent cascade with
  /// fresh processing state.
  CascadedBiquadFilter freshInstance() {
    return CascadedBiquadFilter(
      sampleRate: sampleRate,
      coefficients: coefficients,
    );
  }

  /// Exports the actual normalized coefficients
  /// used for processing.
  Map<String, Object?> toJson() {
    return {
      'schemaVersion': 1,
      'sampleRate': sampleRate,
      'sectionCount': sectionCount,
      'nominalFilterOrder': nominalFilterOrder,
      'isStable': isStable,
      'isIdentity': isIdentity,
      'maximumPoleRadius': maximumPoleRadius,
      'coefficients': coefficients.map((section) => section.toJson()).toList(),
    };
  }
}
