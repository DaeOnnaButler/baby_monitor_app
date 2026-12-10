import 'dart:math' as math;
import 'dart:typed_data';

/// One-sided power spectral density averaged
/// across analyzed audio frames.
///
/// Values are expressed in normalized digital
/// amplitude squared per Hertz (FS²/Hz).
class PowerSpectralDensity {
  final int sampleRate;
  final int fftSize;
  final int frameCount;

  final Float64List _values;

  PowerSpectralDensity({
    required this.sampleRate,
    required this.fftSize,
    required this.frameCount,
    required List<double> values,
  }) : _values = Float64List.fromList(values) {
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

    if (frameCount <= 0) {
      throw ArgumentError.value(
        frameCount,
        'frameCount',
      );
    }

    if (_values.length != fftSize ~/ 2 + 1) {
      throw ArgumentError(
        'Invalid one-sided PSD length.',
      );
    }

    for (final value in _values) {
      if (!value.isFinite || value < 0) {
        throw ArgumentError(
          'PSD values must be finite and nonnegative.',
        );
      }
    }
  }

  int get binCount => _values.length;

  double get frequencyResolution => sampleRate / fftSize;

  double get nyquistFrequency => sampleRate / 2;

  Float64List get values => Float64List.fromList(_values);

  double frequencyAt(int bin) {
    RangeError.checkValidIndex(bin, _values);

    return bin * frequencyResolution;
  }

  double powerDensityAt(int bin) {
    RangeError.checkValidIndex(bin, _values);

    return _values[bin];
  }

  double powerDensityDbAt(
    int bin, {
    double floorDb = -160,
  }) {
    if (!floorDb.isFinite) {
      throw ArgumentError.value(
        floorDb,
        'floorDb',
      );
    }

    final density = powerDensityAt(bin);

    if (density == 0) {
      return floorDb;
    }

    final db = 10 * math.log(density) / math.ln10;

    return math.max(db, floorDb);
  }

  /// Estimated mean-square signal power.
  ///
  /// Includes DC and Nyquist without doubling
  /// their already normalized PSD values.
  double get totalPower {
    var sum = 0.0;

    for (final density in _values) {
      sum += density;
    }

    return sum * frequencyResolution;
  }

  double get estimatedRms => math.sqrt(totalPower);

  double get totalPowerDb => totalPower == 0
      ? double.negativeInfinity
      : 10 * math.log(totalPower) / math.ln10;

  bool get isSilent => totalPower == 0;

  int get strongestBin {
    var strongest = 0;

    for (var bin = 1; bin < binCount; bin++) {
      if (_values[bin] > _values[strongest]) {
        strongest = bin;
      }
    }

    return strongest;
  }

  double? get dominantFrequencyHz =>
      isSilent ? null : frequencyAt(strongestBin);

  double get peakPowerDensity => powerDensityAt(strongestBin);

  Map<String, Object?> toJson() {
    return {
      'sampleRate': sampleRate,
      'fftSize': fftSize,
      'frameCount': frameCount,
      'frequencyResolution': frequencyResolution,
      'nyquistFrequency': nyquistFrequency,
      'totalPower': totalPower,
      'estimatedRms': estimatedRms,
      'totalPowerDb': totalPowerDb.isFinite ? totalPowerDb : null,
      'dominantFrequencyHz': dominantFrequencyHz,
      'values': _values.toList(),
    };
  }
}
