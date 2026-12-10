import 'dart:math' as math;

/// A detected local maximum in an audio spectrum.
///
/// A spectral peak describes an acoustic component.
/// It does not identify the biological or physical
/// source of that component.
class SpectralPeak {
  final int binIndex;

  final double binFrequencyHz;
  final double estimatedFrequencyHz;

  final double amplitude;
  final double estimatedAmplitude;

  SpectralPeak({
    required this.binIndex,
    required this.binFrequencyHz,
    required this.estimatedFrequencyHz,
    required this.amplitude,
    required this.estimatedAmplitude,
  }) {
    if (binIndex < 0) {
      throw ArgumentError.value(
        binIndex,
        'binIndex',
      );
    }

    _validateNonNegative(
      binFrequencyHz,
      'binFrequencyHz',
    );

    _validateNonNegative(
      estimatedFrequencyHz,
      'estimatedFrequencyHz',
    );

    _validateNonNegative(
      amplitude,
      'amplitude',
    );

    _validateNonNegative(
      estimatedAmplitude,
      'estimatedAmplitude',
    );
  }

  static void _validateNonNegative(
    double value,
    String name,
  ) {
    if (!value.isFinite || value < 0) {
      throw ArgumentError.value(value, name);
    }
  }

  double get interpolationOffsetHz => estimatedFrequencyHz - binFrequencyHz;

  double get amplitudeDbfs => amplitude == 0
      ? double.negativeInfinity
      : 20 * math.log(amplitude) / math.ln10;

  double get estimatedAmplitudeDbfs => estimatedAmplitude == 0
      ? double.negativeInfinity
      : 20 * math.log(estimatedAmplitude) / math.ln10;

  Map<String, Object?> toJson() {
    return {
      'binIndex': binIndex,
      'binFrequencyHz': binFrequencyHz,
      'estimatedFrequencyHz': estimatedFrequencyHz,
      'amplitude': amplitude,
      'estimatedAmplitude': estimatedAmplitude,
      'amplitudeDbfs': amplitudeDbfs.isFinite ? amplitudeDbfs : null,
      'estimatedAmplitudeDbfs':
          estimatedAmplitudeDbfs.isFinite ? estimatedAmplitudeDbfs : null,
    };
  }
}
