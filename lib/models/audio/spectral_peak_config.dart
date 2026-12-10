class SpectralPeakConfig {
  final double minimumFrequencyHz;
  final double? maximumFrequencyHz;

  final double minimumAmplitudeDbfs;
  final double minimumRelativePeakDb;

  final double minimumPeakDistanceHz;
  final int maximumPeaks;

  final bool interpolatePeaks;

  SpectralPeakConfig({
    this.minimumFrequencyHz = 0,
    this.maximumFrequencyHz,
    this.minimumAmplitudeDbfs = -100,
    this.minimumRelativePeakDb = -40,
    this.minimumPeakDistanceHz = 10,
    this.maximumPeaks = 10,
    this.interpolatePeaks = true,
  }) {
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

    if (!minimumAmplitudeDbfs.isFinite) {
      throw ArgumentError.value(
        minimumAmplitudeDbfs,
        'minimumAmplitudeDbfs',
      );
    }

    if (!minimumRelativePeakDb.isFinite || minimumRelativePeakDb > 0) {
      throw ArgumentError.value(
        minimumRelativePeakDb,
        'minimumRelativePeakDb',
      );
    }

    if (!minimumPeakDistanceHz.isFinite || minimumPeakDistanceHz < 0) {
      throw ArgumentError.value(
        minimumPeakDistanceHz,
        'minimumPeakDistanceHz',
      );
    }

    if (maximumPeaks < 1 || maximumPeaks > 4096) {
      throw ArgumentError.value(
        maximumPeaks,
        'maximumPeaks',
      );
    }
  }

  double effectiveMaximumFrequency(
    int sampleRate,
  ) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    final nyquist = sampleRate / 2;

    final maximum = maximumFrequencyHz;

    if (maximum == null || maximum > nyquist) {
      return nyquist;
    }

    return maximum;
  }

  Map<String, Object?> toJson() {
    return {
      'minimumFrequencyHz': minimumFrequencyHz,
      'maximumFrequencyHz': maximumFrequencyHz,
      'minimumAmplitudeDbfs': minimumAmplitudeDbfs,
      'minimumRelativePeakDb': minimumRelativePeakDb,
      'minimumPeakDistanceHz': minimumPeakDistanceHz,
      'maximumPeaks': maximumPeaks,
      'interpolatePeaks': interpolatePeaks,
    };
  }
}
