import 'dart:convert';
import 'dart:math' as math;

import 'frequency_band_comparison.dart';
import 'recording_frequency_analysis.dart';

/// Compares two recordings analyzed using
/// matching spectral analysis configurations.
class RecordingSpectralComparison {
  static const int schemaVersion = 1;

  final RecordingFrequencyAnalysis original;

  final RecordingFrequencyAnalysis processed;

  final List<FrequencyBandComparison> bands;

  RecordingSpectralComparison({
    required this.original,
    required this.processed,
  }) : bands = List.unmodifiable(
          _compareBands(original, processed),
        ) {
    if (original.sampleRate != processed.sampleRate ||
        original.numChannels != processed.numChannels ||
        original.channelIndex != processed.channelIndex ||
        original.totalSampleFrames != processed.totalSampleFrames) {
      throw ArgumentError(
        'Recording audio properties must match.',
      );
    }

    if (jsonEncode(original.analysis.config.toJson()) !=
        jsonEncode(processed.analysis.config.toJson())) {
      throw ArgumentError(
        'Spectral analysis configurations must match.',
      );
    }

    if (original.analysis.fftSize != processed.analysis.fftSize ||
        original.analysis.analyzedFrameCount !=
            processed.analysis.analyzedFrameCount) {
      throw ArgumentError(
        'Spectral analysis dimensions must match.',
      );
    }
  }

  static List<FrequencyBandComparison> _compareBands(
    RecordingFrequencyAnalysis original,
    RecordingFrequencyAnalysis processed,
  ) {
    final originalBands = original.analysis.bandAnalysis.bands;

    final processedBands = processed.analysis.bandAnalysis.bands;

    if (originalBands.length != processedBands.length) {
      throw ArgumentError(
        'Frequency band counts must match.',
      );
    }

    final comparisons = <FrequencyBandComparison>[];

    for (final originalBand in originalBands) {
      final processedBand = processed.analysis.bandAnalysis.getBandById(
        originalBand.band.id,
      );

      if (processedBand == null) {
        throw ArgumentError(
          'Missing processed frequency band: '
          '${originalBand.band.id}',
        );
      }

      comparisons.add(
        FrequencyBandComparison(
          original: originalBand,
          processed: processedBand,
        ),
      );
    }

    return comparisons;
  }

  int get sampleRate => original.sampleRate;

  int get channelIndex => original.channelIndex;

  int get fftSize => original.analysis.fftSize;

  double get frequencyResolution => original.analysis.frequencyResolution;

  int get analyzedFrameCount => original.analysis.analyzedFrameCount;

  double get originalTotalPower => original.analysis.spectrum.totalPower;

  double get processedTotalPower => processed.analysis.spectrum.totalPower;

  double? get totalPowerRatio {
    if (originalTotalPower == 0) {
      return null;
    }

    final ratio = processedTotalPower / originalTotalPower;

    return ratio.isFinite ? ratio : null;
  }

  double? get totalPowerGainDb {
    if (originalTotalPower <= 0 || processedTotalPower <= 0) {
      return null;
    }

    return 10 *
        (math.log(processedTotalPower) - math.log(originalTotalPower)) /
        math.ln10;
  }

  double? get totalPowerReductionPercentage {
    final ratio = totalPowerRatio;

    if (ratio == null) {
      return null;
    }

    final reduction = 100 * (1 - ratio);

    return reduction.isFinite ? reduction : null;
  }

  double? get originalDominantFrequencyHz =>
      original.analysis.features.dominantFrequencyHz;

  double? get processedDominantFrequencyHz =>
      processed.analysis.features.dominantFrequencyHz;

  double? get dominantFrequencyShiftHz {
    final before = originalDominantFrequencyHz;
    final after = processedDominantFrequencyHz;

    if (before == null || after == null) {
      return null;
    }

    return after - before;
  }

  double? get spectralCentroidShiftHz {
    final before = original.analysis.features.centroidHz;

    final after = processed.analysis.features.centroidHz;

    if (before == null || after == null) {
      return null;
    }

    return after - before;
  }

  double? get spectralBandwidthShiftHz {
    final before = original.analysis.features.bandwidthHz;

    final after = processed.analysis.features.bandwidthHz;

    if (before == null || after == null) {
      return null;
    }

    return after - before;
  }

  List<FrequencyBandComparison> get attenuatedBands => List.unmodifiable(
        bands.where((band) => band.isAttenuated),
      );

  List<FrequencyBandComparison> get amplifiedBands => List.unmodifiable(
        bands.where((band) => band.isAmplified),
      );

  FrequencyBandComparison? getBandById(String id) {
    for (final comparison in bands) {
      if (comparison.band.id == id) {
        return comparison;
      }
    }

    return null;
  }

  FrequencyBandComparison? get mostAttenuatedBand {
    FrequencyBandComparison? strongest;

    for (final comparison in attenuatedBands) {
      final ratio = comparison.powerRatio;

      if (ratio == null) {
        continue;
      }

      if (strongest == null || ratio < strongest.powerRatio!) {
        strongest = comparison;
      }
    }

    return strongest;
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'comparisonMethod': 'matched_psd_analysis',
      'originalChecksum': original.sourceChecksum,
      'processedChecksum': processed.sourceChecksum,
      'sampleRate': sampleRate,
      'channelIndex': channelIndex,
      'fftSize': fftSize,
      'frequencyResolutionHz': frequencyResolution,
      'analyzedFrameCount': analyzedFrameCount,
      'analysisConfig': original.analysis.config.toJson(),
      'originalTotalPower': originalTotalPower,
      'processedTotalPower': processedTotalPower,
      'totalPowerRatio': totalPowerRatio,
      'totalPowerGainDb': totalPowerGainDb,
      'totalPowerReductionPercentage': totalPowerReductionPercentage,
      'originalDominantFrequencyHz': originalDominantFrequencyHz,
      'processedDominantFrequencyHz': processedDominantFrequencyHz,
      'dominantFrequencyShiftHz': dominantFrequencyShiftHz,
      'spectralCentroidShiftHz': spectralCentroidShiftHz,
      'spectralBandwidthShiftHz': spectralBandwidthShiftHz,
      'originalFeatures': original.analysis.features.toJson(),
      'processedFeatures': processed.analysis.features.toJson(),
      'attenuatedBandCount': attenuatedBands.length,
      'amplifiedBandCount': amplifiedBands.length,
      'mostAttenuatedBandId': mostAttenuatedBand?.band.id,
      'bands': bands.map((comparison) => comparison.toJson()).toList(),
    };
  }
}
