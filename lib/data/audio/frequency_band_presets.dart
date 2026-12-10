import '../../models/audio/frequency_band.dart';

/// General-purpose exploratory frequency bands.
///
/// These ranges are not validated classifications
/// of fetal, maternal, or environmental sounds.
class FrequencyBandPresets {
  FrequencyBandPresets._();

  static final List<FrequencyBand> exploratory = List.unmodifiable([
    FrequencyBand(
      id: 'very_low',
      label: 'Very low frequency',
      minimumHz: 0,
      maximumHz: 20,
    ),
    FrequencyBand(
      id: 'low',
      label: 'Low frequency',
      minimumHz: 20,
      maximumHz: 100,
    ),
    FrequencyBand(
      id: 'lower_mid',
      label: 'Lower mid frequency',
      minimumHz: 100,
      maximumHz: 250,
    ),
    FrequencyBand(
      id: 'mid',
      label: 'Mid frequency',
      minimumHz: 250,
      maximumHz: 500,
    ),
    FrequencyBand(
      id: 'upper_mid',
      label: 'Upper mid frequency',
      minimumHz: 500,
      maximumHz: 1000,
    ),
    FrequencyBand(
      id: 'high',
      label: 'High frequency',
      minimumHz: 1000,
      maximumHz: 2000,
    ),
    FrequencyBand(
      id: 'extended',
      label: 'Extended frequency',
      minimumHz: 2000,
      maximumHz: 4000,
    ),
  ]);

  /// Returns bands that can be represented at the
  /// specified sampling rate.
  static List<FrequencyBand> forSampleRate(
    int sampleRate,
  ) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    return List.unmodifiable(
      exploratory
          .map((band) => band.clipToNyquist(sampleRate))
          .whereType<FrequencyBand>(),
    );
  }

  /// Represents the available frequency interval.
  static FrequencyBand fullSpectrum(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    return FrequencyBand(
      id: 'full_spectrum',
      label: 'Full spectrum',
      minimumHz: 0,
      maximumHz: sampleRate / 2,
    );
  }
}
