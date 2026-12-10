import 'dart:math' as math;

/// Quantitative comparison between two aligned
/// normalized PCM audio signals.
///
/// These measurements describe signal differences,
/// not clinical accuracy or source separation quality.
class SignalComparisonMetrics {
  static const int schemaVersion = 1;

  final int sampleCount;

  final double originalMean;
  final double processedMean;

  final double originalRms;
  final double processedRms;

  final double originalPeak;
  final double processedPeak;

  final double residualRms;
  final double meanAbsoluteError;
  final double maximumAbsoluteDifference;

  final double? pearsonCorrelation;
  final double? cosineSimilarity;

  SignalComparisonMetrics({
    required this.sampleCount,
    required this.originalMean,
    required this.processedMean,
    required this.originalRms,
    required this.processedRms,
    required this.originalPeak,
    required this.processedPeak,
    required this.residualRms,
    required this.meanAbsoluteError,
    required this.maximumAbsoluteDifference,
    required this.pearsonCorrelation,
    required this.cosineSimilarity,
  }) {
    if (sampleCount < 0) {
      throw ArgumentError(
        'Sample count cannot be negative.',
      );
    }

    if (!originalMean.isFinite || !processedMean.isFinite) {
      throw ArgumentError(
        'Signal means must be finite.',
      );
    }

    final measurements = [
      originalRms,
      processedRms,
      originalPeak,
      processedPeak,
      residualRms,
      meanAbsoluteError,
      maximumAbsoluteDifference,
    ];

    if (!measurements.every(
      (value) => value.isFinite && value >= 0,
    )) {
      throw ArgumentError(
        'Signal measurements must be finite '
        'and nonnegative.',
      );
    }

    _validateSimilarity(
      pearsonCorrelation,
      'pearsonCorrelation',
    );

    _validateSimilarity(
      cosineSimilarity,
      'cosineSimilarity',
    );

    if (sampleCount < 2 && pearsonCorrelation != null) {
      throw ArgumentError(
        'Pearson correlation requires at least '
        'two samples.',
      );
    }

    if ((originalRms == 0 || processedRms == 0) && cosineSimilarity != null) {
      throw ArgumentError(
        'Cosine similarity is undefined '
        'for zero-energy signals.',
      );
    }

    if (sampleCount == 0) {
      if (measurements.any((value) => value != 0) ||
          originalMean != 0 ||
          processedMean != 0 ||
          pearsonCorrelation != null ||
          cosineSimilarity != null) {
        throw ArgumentError(
          'Empty signals cannot contain measurements.',
        );
      }
    }
  }

  static void _validateSimilarity(
    double? value,
    String fieldName,
  ) {
    if (value == null) {
      return;
    }

    if (!value.isFinite || value < -1.0 || value > 1.0) {
      throw ArgumentError.value(
        value,
        fieldName,
        'Similarity must be between -1 and 1.',
      );
    }
  }

  bool get isEmpty => sampleCount == 0;

  bool get isOriginalSilent => originalRms == 0;

  bool get isProcessedSilent => processedRms == 0;

  bool get isIdentical => sampleCount > 0 && maximumAbsoluteDifference == 0;

  double get rootMeanSquareError => residualRms;

  double get meanSquareError => residualRms * residualRms;

  double get originalPower => originalRms * originalRms;

  double get processedPower => processedRms * processedRms;

  double get residualPower => residualRms * residualRms;

  double? get rmsGain {
    if (originalRms == 0) {
      return null;
    }

    return processedRms / originalRms;
  }

  double? get rmsGainDb {
    if (originalRms == 0 || processedRms == 0) {
      return null;
    }

    return 20 * (math.log(processedRms) - math.log(originalRms)) / math.ln10;
  }

  double? get rmsReductionPercentage {
    final gain = rmsGain;

    if (gain == null) {
      return null;
    }

    return 100 * (1 - gain);
  }

  double? get relativeResidualPower {
    if (originalRms == 0) {
      return null;
    }

    final ratio = residualRms / originalRms;

    return ratio * ratio;
  }

  double? get relativeResidualPowerPercentage {
    final relativePower = relativeResidualPower;

    if (relativePower == null) {
      return null;
    }

    return relativePower * 100;
  }

  double? get sourceToResidualRatioDb {
    if (originalRms == 0 || residualRms == 0) {
      return null;
    }

    return 20 * (math.log(originalRms) - math.log(residualRms)) / math.ln10;
  }

  double get meanDifference => originalMean - processedMean;

  static double? _finiteOrNull(double? value) {
    if (value == null || !value.isFinite) {
      return null;
    }

    return value;
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'sampleCount': sampleCount,
      'originalMean': originalMean,
      'processedMean': processedMean,
      'meanDifference': meanDifference,
      'originalRms': originalRms,
      'processedRms': processedRms,
      'originalPeak': originalPeak,
      'processedPeak': processedPeak,
      'residualRms': residualRms,
      'meanAbsoluteError': meanAbsoluteError,
      'maximumAbsoluteDifference': maximumAbsoluteDifference,
      'rootMeanSquareError': rootMeanSquareError,
      'meanSquareError': meanSquareError,
      'originalPower': originalPower,
      'processedPower': processedPower,
      'residualPower': residualPower,
      'pearsonCorrelation': pearsonCorrelation,
      'cosineSimilarity': cosineSimilarity,
      'rmsGain': _finiteOrNull(rmsGain),
      'rmsGainDb': _finiteOrNull(rmsGainDb),
      'rmsReductionPercentage': _finiteOrNull(rmsReductionPercentage),
      'relativeResidualPower': _finiteOrNull(relativeResidualPower),
      'relativeResidualPowerPercentage': _finiteOrNull(
        relativeResidualPowerPercentage,
      ),
      'sourceToResidualRatioDb': _finiteOrNull(sourceToResidualRatioDb),
      'isIdentical': isIdentical,
      'isOriginalSilent': isOriginalSilent,
      'isProcessedSilent': isProcessedSilent,
    };
  }
}
