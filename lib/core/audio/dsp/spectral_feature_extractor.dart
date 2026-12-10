import 'dart:math' as math;

import '../../../models/audio/power_spectral_density.dart';
import '../../../models/audio/spectral_features.dart';

/// Extracts power-weighted spectral characteristics
/// from a one-sided power spectral density estimate.
class SpectralFeatureExtractor {
  const SpectralFeatureExtractor();

  SpectralFeatures extract(
    PowerSpectralDensity spectrum,
  ) {
    final totalPower = spectrum.totalPower;

    if (!totalPower.isFinite) {
      throw ArgumentError(
        'Total spectral power must be finite.',
      );
    }

    if (totalPower == 0) {
      return SpectralFeatures(
        sampleRate: spectrum.sampleRate,
        fftSize: spectrum.fftSize,
        analyzedFrameCount: spectrum.frameCount,
        totalPower: 0,
        rmsAmplitude: 0,
        dominantFrequencyHz: null,
        centroidHz: null,
        bandwidthHz: null,
        rolloff85Hz: null,
        rolloff95Hz: null,
        flatness: null,
        entropy: null,
        crestFactor: null,
      );
    }

    final values = spectrum.values;

    final binCount = values.length;
    final resolution = spectrum.frequencyResolution;

    var densitySum = 0.0;
    var maximumDensity = 0.0;

    for (final density in values) {
      densitySum += density;

      maximumDensity = math.max(
        maximumDensity,
        density,
      );
    }

    if (!densitySum.isFinite || densitySum <= 0) {
      throw StateError(
        'Invalid spectral density sum.',
      );
    }

    // Power-weighted spectral centroid.
    var centroid = 0.0;

    for (var bin = 0; bin < binCount; bin++) {
      final probability = values[bin] / densitySum;

      centroid += bin * resolution * probability;
    }

    // Power-weighted spectral bandwidth.
    var variance = 0.0;

    for (var bin = 0; bin < binCount; bin++) {
      final frequency = bin * resolution;

      final difference = frequency - centroid;

      final probability = values[bin] / densitySum;

      variance += difference * difference * probability;
    }

    final bandwidth = math.sqrt(
      math.max(0.0, variance),
    );

    // Spectral rolloff.
    final rolloff85 = _calculateRolloff(
      values,
      densitySum,
      resolution,
      0.85,
    );

    final rolloff95 = _calculateRolloff(
      values,
      densitySum,
      resolution,
      0.95,
    );

    // Spectral flatness.
    final meanDensity = densitySum / binCount;

    var logSum = 0.0;
    var hasZeroDensity = false;

    // Normalized Shannon spectral entropy.
    var entropySum = 0.0;

    for (final density in values) {
      if (density == 0) {
        hasZeroDensity = true;
        continue;
      }

      logSum += math.log(density);

      final probability = density / densitySum;

      if (probability > 0) {
        entropySum -= probability * math.log(probability);
      }
    }

    final flatness = hasZeroDensity
        ? 0.0
        : math
            .exp(
              logSum / binCount - math.log(meanDensity),
            )
            .clamp(0.0, 1.0)
            .toDouble();

    final entropy =
        (entropySum / math.log(binCount)).clamp(0.0, 1.0).toDouble();

    final crestFactor = math.max(
      1.0,
      maximumDensity / meanDensity,
    );

    final nyquist = spectrum.nyquistFrequency;

    return SpectralFeatures(
      sampleRate: spectrum.sampleRate,
      fftSize: spectrum.fftSize,
      analyzedFrameCount: spectrum.frameCount,
      totalPower: totalPower,
      rmsAmplitude: spectrum.estimatedRms,
      dominantFrequencyHz: spectrum.dominantFrequencyHz,
      centroidHz: centroid.clamp(0.0, nyquist).toDouble(),
      bandwidthHz: bandwidth.clamp(0.0, nyquist).toDouble(),
      rolloff85Hz: rolloff85,
      rolloff95Hz: rolloff95,
      flatness: flatness,
      entropy: entropy,
      crestFactor: crestFactor,
    );
  }

  double _calculateRolloff(
    List<double> densities,
    double totalDensity,
    double resolution,
    double fraction,
  ) {
    final target = totalDensity * fraction;

    var cumulative = 0.0;

    for (var bin = 0; bin < densities.length; bin++) {
      cumulative += densities[bin];

      if (cumulative >= target) {
        return bin * resolution;
      }
    }

    return (densities.length - 1) * resolution;
  }
}
