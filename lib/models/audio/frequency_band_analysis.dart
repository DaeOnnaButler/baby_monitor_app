import 'frequency_band_power.dart';

class FrequencyBandAnalysis {
  final int sampleRate;
  final int fftSize;
  final int analyzedFrameCount;

  final double totalSpectrumPower;

  final List<FrequencyBandPower> bands;

  FrequencyBandAnalysis({
    required this.sampleRate,
    required this.fftSize,
    required this.analyzedFrameCount,
    required this.totalSpectrumPower,
    required List<FrequencyBandPower> bands,
  }) : bands = List.unmodifiable(bands) {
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

    if (!totalSpectrumPower.isFinite || totalSpectrumPower < 0) {
      throw ArgumentError.value(
        totalSpectrumPower,
        'totalSpectrumPower',
      );
    }

    final ids = <String>{};

    for (final result in this.bands) {
      if (!ids.add(result.band.id)) {
        throw ArgumentError(
          'Duplicate frequency band ID.',
        );
      }

      if (result.totalSpectrumPower != totalSpectrumPower) {
        throw ArgumentError(
          'Inconsistent total spectrum power.',
        );
      }

      if (!result.band.isWithinNyquist(
        sampleRate,
      )) {
        throw ArgumentError(
          'Frequency band exceeds Nyquist.',
        );
      }
    }
  }

  int get bandCount => bands.length;

  double get frequencyResolution => sampleRate / fftSize;

  double get nyquistFrequency => sampleRate / 2;

  bool get isSilent => totalSpectrumPower == 0;

  bool get hasOverlappingBands {
    for (var i = 0; i < bands.length; i++) {
      for (var j = i + 1; j < bands.length; j++) {
        if (bands[i].band.overlaps(
              bands[j].band,
            )) {
          return true;
        }
      }
    }

    return false;
  }

  FrequencyBandPower? get dominantBand {
    FrequencyBandPower? strongest;

    for (final result in bands) {
      if (!result.hasPower) {
        continue;
      }

      if (strongest == null || result.power > strongest.power) {
        strongest = result;
      }
    }

    return strongest;
  }

  FrequencyBandPower? getBandById(
    String id,
  ) {
    for (final result in bands) {
      if (result.band.id == id) {
        return result;
      }
    }

    return null;
  }

  /// Combined power is only meaningful for
  /// non-overlapping frequency bands.
  double? get coveredPower {
    if (hasOverlappingBands) {
      return null;
    }

    var sum = 0.0;

    for (final result in bands) {
      sum += result.power;
    }

    return sum;
  }

  double? get coveragePercentage {
    final covered = coveredPower;

    if (covered == null || totalSpectrumPower == 0) {
      return null;
    }

    return (covered / totalSpectrumPower).clamp(0.0, 1.0).toDouble() * 100;
  }

  double? get uncoveredPower {
    final covered = coveredPower;

    if (covered == null) {
      return null;
    }

    return (totalSpectrumPower - covered)
        .clamp(0.0, totalSpectrumPower)
        .toDouble();
  }

  Map<String, Object?> toJson() {
    return {
      'sampleRate': sampleRate,
      'fftSize': fftSize,
      'analyzedFrameCount': analyzedFrameCount,
      'frequencyResolution': frequencyResolution,
      'nyquistFrequency': nyquistFrequency,
      'totalSpectrumPower': totalSpectrumPower,
      'isSilent': isSilent,
      'hasOverlappingBands': hasOverlappingBands,
      'coveredPower': coveredPower,
      'uncoveredPower': uncoveredPower,
      'coveragePercentage': coveragePercentage,
      'dominantBandId': dominantBand?.band.id,
      'bands': bands.map((result) => result.toJson()).toList(),
    };
  }
}
