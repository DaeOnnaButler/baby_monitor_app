/// Numerical characteristics of an audio power spectrum.
///
/// These features describe acoustic properties and
/// do not establish the biological source of a signal.
class SpectralFeatures {
  final int sampleRate;
  final int fftSize;
  final int analyzedFrameCount;

  final double totalPower;
  final double rmsAmplitude;

  final double? dominantFrequencyHz;
  final double? centroidHz;
  final double? bandwidthHz;

  final double? rolloff85Hz;
  final double? rolloff95Hz;

  final double? flatness;
  final double? entropy;
  final double? crestFactor;

  SpectralFeatures({
    required this.sampleRate,
    required this.fftSize,
    required this.analyzedFrameCount,
    required this.totalPower,
    required this.rmsAmplitude,
    required this.dominantFrequencyHz,
    required this.centroidHz,
    required this.bandwidthHz,
    required this.rolloff85Hz,
    required this.rolloff95Hz,
    required this.flatness,
    required this.entropy,
    required this.crestFactor,
  }) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    if (fftSize < 2 || (fftSize & (fftSize - 1)) != 0) {
      throw ArgumentError.value(
        fftSize,
        'fftSize',
      );
    }

    if (analyzedFrameCount <= 0) {
      throw ArgumentError.value(
        analyzedFrameCount,
        'analyzedFrameCount',
      );
    }

    _validateNonNegative(
      totalPower,
      'totalPower',
    );

    _validateNonNegative(
      rmsAmplitude,
      'rmsAmplitude',
    );

    _validateFrequency(
      dominantFrequencyHz,
      'dominantFrequencyHz',
    );

    _validateFrequency(
      centroidHz,
      'centroidHz',
    );

    _validateFrequency(
      bandwidthHz,
      'bandwidthHz',
    );

    _validateFrequency(
      rolloff85Hz,
      'rolloff85Hz',
    );

    _validateFrequency(
      rolloff95Hz,
      'rolloff95Hz',
    );

    _validateUnitInterval(
      flatness,
      'flatness',
    );

    _validateUnitInterval(
      entropy,
      'entropy',
    );

    if (crestFactor != null && (!crestFactor!.isFinite || crestFactor! < 1)) {
      throw ArgumentError.value(
        crestFactor,
        'crestFactor',
      );
    }

    if (rolloff85Hz != null &&
        rolloff95Hz != null &&
        rolloff85Hz! > rolloff95Hz!) {
      throw ArgumentError(
        '85% rolloff cannot exceed 95% rolloff.',
      );
    }

    final features = [
      dominantFrequencyHz,
      centroidHz,
      bandwidthHz,
      rolloff85Hz,
      rolloff95Hz,
      flatness,
      entropy,
      crestFactor,
    ];

    if (isSilent) {
      if (rmsAmplitude != 0 || features.any((value) => value != null)) {
        throw ArgumentError(
          'Silent spectra must have undefined '
          'spectral shape features.',
        );
      }
    } else if (features.any((value) => value == null)) {
      throw ArgumentError(
        'Non-silent spectra require spectral features.',
      );
    }
  }

  double get nyquistFrequency => sampleRate / 2;

  double get frequencyResolution => sampleRate / fftSize;

  bool get isSilent => totalPower == 0;

  bool get hasSpectralFeatures => !isSilent && centroidHz != null;

  static void _validateNonNegative(
    double value,
    String name,
  ) {
    if (!value.isFinite || value < 0) {
      throw ArgumentError.value(value, name);
    }
  }

  void _validateFrequency(
    double? value,
    String name,
  ) {
    if (value == null) return;

    if (!value.isFinite || value < 0 || value > nyquistFrequency) {
      throw ArgumentError.value(value, name);
    }
  }

  static void _validateUnitInterval(
    double? value,
    String name,
  ) {
    if (value == null) return;

    if (!value.isFinite || value < 0 || value > 1) {
      throw ArgumentError.value(value, name);
    }
  }

  Map<String, Object?> toJson() {
    return {
      'sampleRate': sampleRate,
      'fftSize': fftSize,
      'analyzedFrameCount': analyzedFrameCount,
      'frequencyResolution': frequencyResolution,
      'nyquistFrequency': nyquistFrequency,
      'totalPower': totalPower,
      'rmsAmplitude': rmsAmplitude,
      'dominantFrequencyHz': dominantFrequencyHz,
      'centroidHz': centroidHz,
      'bandwidthHz': bandwidthHz,
      'rolloff85Hz': rolloff85Hz,
      'rolloff95Hz': rolloff95Hz,
      'flatness': flatness,
      'entropy': entropy,
      'crestFactor': crestFactor,
      'isSilent': isSilent,
    };
  }
}
