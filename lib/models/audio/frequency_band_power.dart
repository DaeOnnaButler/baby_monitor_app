import 'dart:math' as math;

import 'frequency_band.dart';

/// Integrated spectral power within a frequency band.
///
/// Power is expressed in normalized digital
/// amplitude squared, not calibrated acoustic units.
class FrequencyBandPower {
  final FrequencyBand band;

  final double power;
  final double totalSpectrumPower;

  final int contributingBinCount;

  FrequencyBandPower({
    required this.band,
    required this.power,
    required this.totalSpectrumPower,
    required this.contributingBinCount,
  }) {
    if (!power.isFinite || power < 0) {
      throw ArgumentError.value(
        power,
        'power',
      );
    }

    if (!totalSpectrumPower.isFinite || totalSpectrumPower < 0) {
      throw ArgumentError.value(
        totalSpectrumPower,
        'totalSpectrumPower',
      );
    }

    final tolerance = totalSpectrumPower * 1e-10;

    if (power > totalSpectrumPower + tolerance) {
      throw ArgumentError(
        'Band power cannot exceed total spectrum power.',
      );
    }

    if (contributingBinCount < 0) {
      throw ArgumentError.value(
        contributingBinCount,
        'contributingBinCount',
      );
    }

    if (contributingBinCount == 0 && power > 0) {
      throw ArgumentError(
        'Positive power requires contributing bins.',
      );
    }
  }

  bool get hasPower => power > 0;

  bool get hasFrequencyCoverage => contributingBinCount > 0;

  double? get relativePower {
    if (totalSpectrumPower == 0) {
      return null;
    }

    return (power / totalSpectrumPower).clamp(0.0, 1.0).toDouble();
  }

  double? get percentage {
    final relative = relativePower;

    return relative == null ? null : relative * 100;
  }

  double get rmsAmplitude => math.sqrt(power);

  double get powerDb =>
      power == 0 ? double.negativeInfinity : 10 * math.log(power) / math.ln10;

  double? get relativePowerDb {
    final relative = relativePower;

    if (relative == null) {
      return null;
    }

    if (relative == 0) {
      return double.negativeInfinity;
    }

    return 10 * math.log(relative) / math.ln10;
  }

  Map<String, Object?> toJson() {
    final relativeDb = relativePowerDb;

    return {
      'band': band.toJson(),
      'power': power,
      'totalSpectrumPower': totalSpectrumPower,
      'relativePower': relativePower,
      'percentage': percentage,
      'rmsAmplitude': rmsAmplitude,
      'powerDb': powerDb.isFinite ? powerDb : null,
      'relativePowerDb':
          relativeDb != null && relativeDb.isFinite ? relativeDb : null,
      'contributingBinCount': contributingBinCount,
    };
  }
}
