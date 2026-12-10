import 'stft_config.dart';

class SpectrogramConfig {
  final StftConfig stftConfig;
  final double minimumFrequencyHz;
  final double? maximumFrequencyHz;
  final double minimumDb;
  final double maximumDb;
  final int maximumTimeBins;
  final int maximumFrequencyBins;

  SpectrogramConfig({
    StftConfig? stftConfig,
    this.minimumFrequencyHz = 0.0,
    this.maximumFrequencyHz,
    this.minimumDb = -100.0,
    this.maximumDb = 0.0,
    this.maximumTimeBins = 1200,
    this.maximumFrequencyBins = 1024,
  }) : stftConfig = stftConfig ?? StftConfig() {
    if (!minimumFrequencyHz.isFinite || minimumFrequencyHz < 0) {
      throw ArgumentError.value(
        minimumFrequencyHz,
        'minimumFrequencyHz',
      );
    }

    final maximum = maximumFrequencyHz;

    if (maximum != null &&
        (!maximum.isFinite || maximum <= minimumFrequencyHz)) {
      throw ArgumentError.value(
        maximum,
        'maximumFrequencyHz',
      );
    }

    if (!minimumDb.isFinite || !maximumDb.isFinite || minimumDb >= maximumDb) {
      throw ArgumentError(
        'Invalid spectrogram display range.',
      );
    }

    if (maximumTimeBins <= 0 || maximumTimeBins > 4096) {
      throw ArgumentError.value(
        maximumTimeBins,
        'maximumTimeBins',
      );
    }

    if (maximumFrequencyBins <= 0 || maximumFrequencyBins > 4096) {
      throw ArgumentError.value(
        maximumFrequencyBins,
        'maximumFrequencyBins',
      );
    }

    if (maximumTimeBins * maximumFrequencyBins > 4194304) {
      throw ArgumentError(
        'Spectrogram exceeds the supported cell limit.',
      );
    }
  }

  double effectiveMaximumFrequency(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    final nyquist = sampleRate / 2.0;

    final maximum = maximumFrequencyHz == null
        ? nyquist
        : maximumFrequencyHz!.clamp(0.0, nyquist).toDouble();

    if (minimumFrequencyHz >= maximum) {
      throw ArgumentError(
        'Frequency range is outside the supported '
        'recording bandwidth.',
      );
    }

    return maximum;
  }

  double normalizeDb(double db) {
    if (!db.isFinite) {
      throw ArgumentError.value(db, 'db');
    }

    return ((db - minimumDb) / (maximumDb - minimumDb))
        .clamp(0.0, 1.0)
        .toDouble();
  }

  Map<String, Object?> toJson() {
    return {
      'stftConfig': stftConfig.toJson(),
      'minimumFrequencyHz': minimumFrequencyHz,
      'maximumFrequencyHz': maximumFrequencyHz,
      'minimumDb': minimumDb,
      'maximumDb': maximumDb,
      'maximumTimeBins': maximumTimeBins,
      'maximumFrequencyBins': maximumFrequencyBins,
    };
  }
}
