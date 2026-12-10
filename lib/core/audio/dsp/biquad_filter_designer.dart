import 'dart:math' as math;

import '../../../models/audio/biquad_coefficients.dart';
import '../../../models/audio/digital_filter_config.dart';
import '../../../models/audio/digital_filter_type.dart';
import 'biquad_filter.dart';

/// Designs second-order digital audio filters.
///
/// Coefficients are calculated using the actual
/// sample rate of the source recording.
class BiquadFilterDesigner {
  const BiquadFilterDesigner();

  /// Designs normalized biquad coefficients
  /// from a validated filter configuration.
  BiquadCoefficients design({
    required DigitalFilterConfig config,
    required int sampleRate,
  }) {
    config.validateForSampleRate(sampleRate);

    switch (config.type) {
      case DigitalFilterType.lowPass:
        return lowPass(
          cutoffHz: config.cutoffFrequencyHz!,
          sampleRate: sampleRate,
          qualityFactor: config.qualityFactor,
        );

      case DigitalFilterType.highPass:
        return highPass(
          cutoffHz: config.cutoffFrequencyHz!,
          sampleRate: sampleRate,
          qualityFactor: config.qualityFactor,
        );

      case DigitalFilterType.bandPass:
        return bandPass(
          lowerFrequencyHz: config.lowerFrequencyHz!,
          upperFrequencyHz: config.upperFrequencyHz!,
          sampleRate: sampleRate,
        );

      case DigitalFilterType.notch:
        return notch(
          centerFrequencyHz: config.centerFrequencyHz!,
          sampleRate: sampleRate,
          qualityFactor: config.qualityFactor,
        );
    }
  }

  /// Designs a second-order low-pass filter.
  BiquadCoefficients lowPass({
    required double cutoffHz,
    required int sampleRate,
    double qualityFactor = DigitalFilterConfig.butterworthQ,
  }) {
    final config = DigitalFilterConfig.lowPass(
      cutoffHz: cutoffHz,
      qualityFactor: qualityFactor,
    );

    config.validateForSampleRate(sampleRate);

    final omega = 2 * math.pi * cutoffHz / sampleRate;

    final cosine = math.cos(omega);
    final sine = math.sin(omega);

    final alpha = sine / (2 * qualityFactor);

    final halfSine = math.sin(omega / 2);
    final gain = halfSine * halfSine;

    return BiquadCoefficients.normalized(
      b0: gain,
      b1: 2 * gain,
      b2: gain,
      a0: 1 + alpha,
      a1: -2 * cosine,
      a2: 1 - alpha,
    );
  }

  /// Designs a second-order high-pass filter.
  BiquadCoefficients highPass({
    required double cutoffHz,
    required int sampleRate,
    double qualityFactor = DigitalFilterConfig.butterworthQ,
  }) {
    final config = DigitalFilterConfig.highPass(
      cutoffHz: cutoffHz,
      qualityFactor: qualityFactor,
    );

    config.validateForSampleRate(sampleRate);

    final omega = 2 * math.pi * cutoffHz / sampleRate;

    final cosine = math.cos(omega);
    final sine = math.sin(omega);

    final alpha = sine / (2 * qualityFactor);

    final halfCosine = math.cos(omega / 2);
    final gain = halfCosine * halfCosine;

    return BiquadCoefficients.normalized(
      b0: gain,
      b1: -2 * gain,
      b2: gain,
      a0: 1 + alpha,
      a1: -2 * cosine,
      a2: 1 - alpha,
    );
  }

  /// Designs a constant-peak-gain band-pass filter.
  ///
  /// The requested lower and upper frequencies
  /// correspond to the half-power points.
  ///
  /// Frequency prewarping compensates for the
  /// nonlinear frequency mapping introduced by
  /// the bilinear transform.
  BiquadCoefficients bandPass({
    required double lowerFrequencyHz,
    required double upperFrequencyHz,
    required int sampleRate,
  }) {
    final config = DigitalFilterConfig.bandPass(
      lowerFrequencyHz: lowerFrequencyHz,
      upperFrequencyHz: upperFrequencyHz,
    );

    config.validateForSampleRate(sampleRate);

    final warpedLower = math.tan(
      math.pi * lowerFrequencyHz / sampleRate,
    );

    final warpedUpper = math.tan(
      math.pi * upperFrequencyHz / sampleRate,
    );

    final warpedCenter = math.sqrt(warpedLower) * math.sqrt(warpedUpper);

    final warpedBandwidth = warpedUpper - warpedLower;

    if (!warpedCenter.isFinite ||
        !warpedBandwidth.isFinite ||
        warpedCenter <= 0 ||
        warpedBandwidth <= 0) {
      throw StateError(
        'Invalid prewarped band-pass frequencies.',
      );
    }

    final warpedQ = warpedCenter / warpedBandwidth;

    if (!warpedQ.isFinite || warpedQ <= 0) {
      throw StateError(
        'Invalid prewarped quality factor.',
      );
    }

    final omega = 2 * math.atan(warpedCenter);

    final cosine = math.cos(omega);
    final sine = math.sin(omega);

    final alpha = sine / (2 * warpedQ);

    return BiquadCoefficients.normalized(
      b0: alpha,
      b1: 0,
      b2: -alpha,
      a0: 1 + alpha,
      a1: -2 * cosine,
      a2: 1 - alpha,
    );
  }

  /// Designs a second-order notch filter.
  ///
  /// Higher quality factors produce a narrower
  /// attenuation region around the center frequency.
  BiquadCoefficients notch({
    required double centerFrequencyHz,
    required int sampleRate,
    double qualityFactor = DigitalFilterConfig.defaultNotchQ,
  }) {
    final config = DigitalFilterConfig.notch(
      centerFrequencyHz: centerFrequencyHz,
      qualityFactor: qualityFactor,
    );

    config.validateForSampleRate(sampleRate);

    final omega = 2 * math.pi * centerFrequencyHz / sampleRate;

    final cosine = math.cos(omega);
    final sine = math.sin(omega);

    final alpha = sine / (2 * qualityFactor);

    return BiquadCoefficients.normalized(
      b0: 1,
      b1: -2 * cosine,
      b2: 1,
      a0: 1 + alpha,
      a1: -2 * cosine,
      a2: 1 - alpha,
    );
  }

  /// Calculates the actual digital peak frequency
  /// of a prewarped band-pass filter.
  double bandPassPeakFrequencyHz({
    required double lowerFrequencyHz,
    required double upperFrequencyHz,
    required int sampleRate,
  }) {
    final config = DigitalFilterConfig.bandPass(
      lowerFrequencyHz: lowerFrequencyHz,
      upperFrequencyHz: upperFrequencyHz,
    );

    config.validateForSampleRate(sampleRate);

    final warpedLower = math.tan(
      math.pi * lowerFrequencyHz / sampleRate,
    );

    final warpedUpper = math.tan(
      math.pi * upperFrequencyHz / sampleRate,
    );

    final warpedCenter = math.sqrt(warpedLower) * math.sqrt(warpedUpper);

    return sampleRate * math.atan(warpedCenter) / math.pi;
  }

  /// Creates a fresh, stateful filter instance
  /// using the requested configuration.
  BiquadFilter createFilter({
    required DigitalFilterConfig config,
    required int sampleRate,
  }) {
    final coefficients = design(
      config: config,
      sampleRate: sampleRate,
    );

    return BiquadFilter(
      coefficients: coefficients,
    );
  }
}
