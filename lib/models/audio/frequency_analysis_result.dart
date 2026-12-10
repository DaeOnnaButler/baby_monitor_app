import 'frequency_analysis_config.dart';
import 'frequency_band_analysis.dart';
import 'power_spectral_density.dart';
import 'spectral_features.dart';
import 'temporal_spectral_frame.dart';

class FrequencyAnalysisResult {
  final FrequencyAnalysisConfig config;

  final PowerSpectralDensity spectrum;

  final FrequencyBandAnalysis bandAnalysis;

  final SpectralFeatures features;

  final int totalSamples;

  final int skippedPartialFrames;

  final int temporalSamplingStride;

  final List<TemporalSpectralFrame> temporalFrames;

  FrequencyAnalysisResult({
    required this.config,
    required this.spectrum,
    required this.bandAnalysis,
    required this.features,
    required this.totalSamples,
    required this.skippedPartialFrames,
    required this.temporalSamplingStride,
    required List<TemporalSpectralFrame> temporalFrames,
  }) : temporalFrames = List.unmodifiable(temporalFrames) {
    if (totalSamples <= 0 ||
        skippedPartialFrames < 0 ||
        temporalSamplingStride < 1) {
      throw ArgumentError(
        'Invalid analysis coverage.',
      );
    }

    if (bandAnalysis.sampleRate != spectrum.sampleRate ||
        features.sampleRate != spectrum.sampleRate ||
        bandAnalysis.fftSize != spectrum.fftSize ||
        features.fftSize != spectrum.fftSize ||
        config.stftConfig.fftSize != spectrum.fftSize ||
        bandAnalysis.analyzedFrameCount != spectrum.frameCount ||
        features.analyzedFrameCount != spectrum.frameCount ||
        bandAnalysis.totalSpectrumPower != spectrum.totalPower ||
        features.totalPower != spectrum.totalPower) {
      throw ArgumentError(
        'Inconsistent frequency analysis results.',
      );
    }

    if (this.temporalFrames.length > config.maximumTemporalFrames) {
      throw ArgumentError(
        'Temporal frame limit exceeded.',
      );
    }

    if (!config.collectTemporalFeatures && this.temporalFrames.isNotEmpty) {
      throw ArgumentError(
        'Temporal feature collection is disabled.',
      );
    }

    var previousIndex = -1;

    for (final frame in this.temporalFrames) {
      if (frame.frameIndex <= previousIndex ||
          frame.sampleRate != sampleRate ||
          frame.features.fftSize != fftSize ||
          frame.endSampleExclusive > totalSamples) {
        throw ArgumentError(
          'Invalid temporal frame sequence.',
        );
      }

      previousIndex = frame.frameIndex;
    }
  }

  int get sampleRate => spectrum.sampleRate;

  int get fftSize => spectrum.fftSize;

  int get analyzedFrameCount => spectrum.frameCount;

  int get retainedTemporalFrameCount => temporalFrames.length;

  double get durationSeconds => totalSamples / sampleRate;

  double get frequencyResolution => spectrum.frequencyResolution;

  bool get hasTemporalFeatures => temporalFrames.isNotEmpty;

  bool get isTemporalDownsampled =>
      config.collectTemporalFeatures &&
      retainedTemporalFrameCount < analyzedFrameCount;

  bool get isSilent => spectrum.isSilent;

  double? get dominantFrequencyHz => features.dominantFrequencyHz;

  Map<String, Object?> toJson({
    bool includeSpectrum = true,
    bool includeTemporalFrames = true,
  }) {
    return {
      'config': config.toJson(),
      'sampleRate': sampleRate,
      'fftSize': fftSize,
      'totalSamples': totalSamples,
      'durationSeconds': durationSeconds,
      'frequencyResolution': frequencyResolution,
      'analyzedFrameCount': analyzedFrameCount,
      'skippedPartialFrames': skippedPartialFrames,
      'retainedTemporalFrameCount': retainedTemporalFrameCount,
      'temporalSamplingStride': temporalSamplingStride,
      'isTemporalDownsampled': isTemporalDownsampled,
      'isSilent': isSilent,
      'features': features.toJson(),
      'bandAnalysis': bandAnalysis.toJson(),
      if (includeSpectrum) 'spectrum': spectrum.toJson(),
      if (includeTemporalFrames)
        'temporalFrames':
            temporalFrames.map((frame) => frame.toJson()).toList(),
    };
  }
}
