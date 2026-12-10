import 'dart:math' as math;

import 'frequency_band.dart';
import 'frequency_band_power.dart';

/// Compares spectral power within the same
/// frequency band across two recordings.
class FrequencyBandComparison {
  static const int schemaVersion = 1;

  final FrequencyBandPower original;
  final FrequencyBandPower processed;

  FrequencyBandComparison({
    required this.original,
    required this.processed,
  }) {
    if (original.band.id != processed.band.id ||
        original.band.minimumHz != processed.band.minimumHz ||
        original.band.maximumHz != processed.band.maximumHz) {
      throw ArgumentError(
        'Compared frequency bands must match.',
      );
    }

    if (original.contributingBinCount != processed.contributingBinCount) {
      throw ArgumentError(
        'Compared frequency bin counts must match.',
      );
    }
  }

  FrequencyBand get band => original.band;

  double get originalPower => original.power;

  double get processedPower => processed.power;

  double get powerDifference => processedPower - originalPower;

  double? get powerRatio {
    if (originalPower == 0) {
      return null;
    }

    final ratio = processedPower / originalPower;

    return ratio.isFinite ? ratio : null;
  }

  double? get powerReductionPercentage {
    final ratio = powerRatio;

    if (ratio == null) {
      return null;
    }

    final reduction = 100 * (1 - ratio);

    return reduction.isFinite ? reduction : null;
  }

  double? get gainDb {
    if (originalPower <= 0 || processedPower <= 0) {
      return null;
    }

    return 10 *
        (math.log(processedPower) - math.log(originalPower)) /
        math.ln10;
  }

  double? get attenuationDb {
    final gain = gainDb;

    return gain == null ? null : -gain;
  }

  bool get isAttenuated => processedPower < originalPower;

  bool get isAmplified => processedPower > originalPower;

  bool get isUnchanged => processedPower == originalPower;

  bool get isCompletelyAttenuated => originalPower > 0 && processedPower == 0;

  bool get hasNewSpectralPower => originalPower == 0 && processedPower > 0;

  bool get isSilent => originalPower == 0 && processedPower == 0;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'band': band.toJson(),
      'originalPower': originalPower,
      'processedPower': processedPower,
      'powerDifference': powerDifference,
      'powerRatio': powerRatio,
      'powerReductionPercentage': powerReductionPercentage,
      'gainDb': gainDb,
      'attenuationDb': attenuationDb,
      'originalRelativePower': original.relativePower,
      'processedRelativePower': processed.relativePower,
      'contributingBinCount': original.contributingBinCount,
      'isAttenuated': isAttenuated,
      'isAmplified': isAmplified,
      'isUnchanged': isUnchanged,
      'isCompletelyAttenuated': isCompletelyAttenuated,
      'hasNewSpectralPower': hasNewSpectralPower,
      'isSilent': isSilent,
    };
  }
}
