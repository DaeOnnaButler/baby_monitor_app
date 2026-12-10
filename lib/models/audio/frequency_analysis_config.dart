import '../../data/audio/frequency_band_presets.dart';

import 'frequency_band.dart';
import 'spectral_peak_config.dart';
import 'stft_config.dart';

class FrequencyAnalysisConfig {
  final StftConfig stftConfig;

  final SpectralPeakConfig peakConfig;

  final List<FrequencyBand> frequencyBands;

  final bool includePartialFrames;

  final bool collectTemporalFeatures;

  final int maximumTemporalFrames;

  FrequencyAnalysisConfig({
    StftConfig? stftConfig,
    SpectralPeakConfig? peakConfig,
    List<FrequencyBand>? frequencyBands,
    this.includePartialFrames = false,
    this.collectTemporalFeatures = true,
    this.maximumTemporalFrames = 1000,
  })  : stftConfig = stftConfig ?? StftConfig(),
        peakConfig = peakConfig ?? SpectralPeakConfig(),
        frequencyBands = List.unmodifiable(
          frequencyBands ?? FrequencyBandPresets.exploratory,
        ) {
    if (maximumTemporalFrames < 1 || maximumTemporalFrames > 10000) {
      throw ArgumentError.value(
        maximumTemporalFrames,
        'maximumTemporalFrames',
      );
    }

    final ids = <String>{};

    for (final band in this.frequencyBands) {
      if (!ids.add(band.id)) {
        throw ArgumentError(
          'Duplicate frequency band ID: ${band.id}',
        );
      }
    }
  }

  Map<String, Object?> toJson() {
    return {
      'stftConfig': stftConfig.toJson(),
      'peakConfig': peakConfig.toJson(),
      'frequencyBands': frequencyBands.map((band) => band.toJson()).toList(),
      'includePartialFrames': includePartialFrames,
      'collectTemporalFeatures': collectTemporalFeatures,
      'maximumTemporalFrames': maximumTemporalFrames,
    };
  }
}
