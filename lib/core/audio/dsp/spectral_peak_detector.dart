import 'dart:math' as math;
import 'dart:typed_data';

import '../../../models/audio/spectral_peak.dart';
import '../../../models/audio/spectral_peak_config.dart';
import '../../../models/audio/stft_frame.dart';

class SpectralPeakDetector {
  const SpectralPeakDetector();

  /// Detects local spectral maxima in an STFT frame.
  ///
  /// Results are ranked by estimated amplitude,
  /// strongest first.
  List<SpectralPeak> detect(
    StftFrame frame, {
    SpectralPeakConfig? config,
  }) {
    final settings = config ?? SpectralPeakConfig();

    final binCount = frame.frequencyBinCount;

    if (binCount < 3) {
      return const [];
    }

    final minimumFrequency = settings.minimumFrequencyHz;

    final maximumFrequency = settings.effectiveMaximumFrequency(
      frame.sampleRate,
    );

    if (minimumFrequency > maximumFrequency) {
      return const [];
    }

    final amplitudes = Float64List(binCount);

    var strongestAmplitude = 0.0;

    for (var bin = 0; bin < binCount; bin++) {
      final amplitude = frame.amplitudeAt(bin);

      amplitudes[bin] = amplitude;

      final frequency = frame.frequencyAt(bin);

      if (frequency >= minimumFrequency && frequency <= maximumFrequency) {
        strongestAmplitude = math.max(
          strongestAmplitude,
          amplitude,
        );
      }
    }

    if (strongestAmplitude <= 0) {
      return const [];
    }

    final absoluteThreshold = math
        .pow(
          10,
          settings.minimumAmplitudeDbfs / 20,
        )
        .toDouble();

    final relativeThreshold = strongestAmplitude *
        math
            .pow(
              10,
              settings.minimumRelativePeakDb / 20,
            )
            .toDouble();

    final threshold = math.max(
      absoluteThreshold,
      relativeThreshold,
    );

    final candidates = <SpectralPeak>[];

    // DC and Nyquist are excluded because
    // three-point interpolation requires
    // neighboring bins on both sides.
    for (var bin = 1; bin < binCount - 1; bin++) {
      final frequency = frame.frequencyAt(bin);

      if (frequency < minimumFrequency || frequency > maximumFrequency) {
        continue;
      }

      final left = amplitudes[bin - 1];
      final center = amplitudes[bin];
      final right = amplitudes[bin + 1];

      if (center <= 0 || center < threshold) {
        continue;
      }

      // Deterministic handling of flat-topped
      // local maxima.
      if (center <= left || center < right) {
        continue;
      }

      var offset = 0.0;
      var estimatedAmplitude = center;

      if (settings.interpolatePeaks) {
        final denominator = left - 2 * center + right;

        if (denominator < 0) {
          offset =
              (0.5 * (left - right) / denominator).clamp(-0.5, 0.5).toDouble();

          estimatedAmplitude = center - 0.25 * (left - right) * offset;
        }
      }

      final estimatedFrequency = frequency + offset * frame.frequencyResolution;

      if (estimatedFrequency < minimumFrequency ||
          estimatedFrequency > maximumFrequency) {
        continue;
      }

      candidates.add(
        SpectralPeak(
          binIndex: bin,
          binFrequencyHz: frequency,
          estimatedFrequencyHz: estimatedFrequency,
          amplitude: center,
          estimatedAmplitude: estimatedAmplitude,
        ),
      );
    }

    candidates.sort((a, b) {
      final amplitudeOrder = b.estimatedAmplitude.compareTo(
        a.estimatedAmplitude,
      );

      if (amplitudeOrder != 0) {
        return amplitudeOrder;
      }

      return a.estimatedFrequencyHz.compareTo(
        b.estimatedFrequencyHz,
      );
    });

    final selected = <SpectralPeak>[];

    for (final candidate in candidates) {
      final tooClose = selected.any(
        (existing) =>
            (existing.estimatedFrequencyHz - candidate.estimatedFrequencyHz)
                .abs() <
            settings.minimumPeakDistanceHz,
      );

      if (tooClose) {
        continue;
      }

      selected.add(candidate);

      if (selected.length >= settings.maximumPeaks) {
        break;
      }
    }

    return List.unmodifiable(selected);
  }
}
