import '../../../data/audio/frequency_band_presets.dart';
import '../../../models/audio/frequency_band.dart';
import '../../../models/audio/frequency_band_analysis.dart';
import '../../../models/audio/frequency_band_power.dart';
import '../../../models/audio/power_spectral_density.dart';

class FrequencyBandAnalyzer {
  const FrequencyBandAnalyzer();

  /// Integrates one-sided PSD values across
  /// configurable frequency bands.
  ///
  /// Uses FFT bin-center assignment. Adjacent
  /// bands do not double-count shared boundaries.
  FrequencyBandAnalysis analyze(
    PowerSpectralDensity spectrum, {
    List<FrequencyBand>? bands,
    bool clipToNyquist = true,
  }) {
    final requestedBands = bands ??
        FrequencyBandPresets.forSampleRate(
          spectrum.sampleRate,
        );

    final totalPower = spectrum.totalPower;

    final results = <FrequencyBandPower>[];

    final ids = <String>{};

    for (final requested in requestedBands) {
      if (!ids.add(requested.id)) {
        throw ArgumentError(
          'Duplicate frequency band ID: '
          '${requested.id}',
        );
      }

      FrequencyBand? effectiveBand;

      if (clipToNyquist) {
        effectiveBand = requested.clipToNyquist(
          spectrum.sampleRate,
        );

        if (effectiveBand == null) {
          continue;
        }
      } else {
        if (!requested.isWithinNyquist(
          spectrum.sampleRate,
        )) {
          throw ArgumentError(
            'Frequency band exceeds Nyquist: '
            '${requested.id}',
          );
        }

        effectiveBand = requested;
      }

      results.add(
        _analyzeBand(
          spectrum,
          effectiveBand,
          totalPower,
        ),
      );
    }

    return FrequencyBandAnalysis(
      sampleRate: spectrum.sampleRate,
      fftSize: spectrum.fftSize,
      analyzedFrameCount: spectrum.frameCount,
      totalSpectrumPower: totalPower,
      bands: results,
    );
  }

  FrequencyBandPower _analyzeBand(
    PowerSpectralDensity spectrum,
    FrequencyBand band,
    double totalPower,
  ) {
    var power = 0.0;
    var contributingBins = 0;

    final resolution = spectrum.frequencyResolution;

    final nyquist = spectrum.nyquistFrequency;

    for (var bin = 0; bin < spectrum.binCount; bin++) {
      final frequency = spectrum.frequencyAt(bin);

      // Include the exact Nyquist endpoint
      // when the band reaches Nyquist.
      final isNyquistEndpoint = bin == spectrum.binCount - 1 &&
          band.maximumHz == nyquist &&
          frequency >= band.minimumHz;

      if (!band.contains(frequency) && !isNyquistEndpoint) {
        continue;
      }

      power += spectrum.powerDensityAt(bin) * resolution;

      contributingBins++;
    }

    return FrequencyBandPower(
      band: band,
      power: power,
      totalSpectrumPower: totalPower,
      contributingBinCount: contributingBins,
    );
  }
}
