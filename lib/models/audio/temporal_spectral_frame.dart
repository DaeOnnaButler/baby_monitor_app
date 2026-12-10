import 'spectral_features.dart';
import 'spectral_peak.dart';

class TemporalSpectralFrame {
  final int frameIndex;

  final int startSample;
  final int validSampleCount;

  final int sampleRate;

  final bool isPartialFrame;

  final SpectralFeatures features;

  final List<SpectralPeak> peaks;

  TemporalSpectralFrame({
    required this.frameIndex,
    required this.startSample,
    required this.validSampleCount,
    required this.sampleRate,
    required this.isPartialFrame,
    required this.features,
    required List<SpectralPeak> peaks,
  }) : peaks = List.unmodifiable(peaks) {
    if (frameIndex < 0 ||
        startSample < 0 ||
        validSampleCount <= 0 ||
        sampleRate <= 0) {
      throw ArgumentError(
        'Invalid temporal frame properties.',
      );
    }

    if (features.sampleRate != sampleRate) {
      throw ArgumentError(
        'Inconsistent sample rate.',
      );
    }

    if (features.analyzedFrameCount != 1) {
      throw ArgumentError(
        'Temporal features must describe one frame.',
      );
    }
  }

  int get endSampleExclusive => startSample + validSampleCount;

  double get startTimeSeconds => startSample / sampleRate;

  double get endTimeSeconds => endSampleExclusive / sampleRate;

  double get centerTimeSeconds =>
      (startSample + validSampleCount / 2) / sampleRate;

  double get durationSeconds => validSampleCount / sampleRate;

  SpectralPeak? get strongestPeak => peaks.isEmpty ? null : peaks.first;

  bool get isSilent => features.isSilent;

  Map<String, Object?> toJson() {
    return {
      'frameIndex': frameIndex,
      'startSample': startSample,
      'validSampleCount': validSampleCount,
      'sampleRate': sampleRate,
      'startTimeSeconds': startTimeSeconds,
      'endTimeSeconds': endTimeSeconds,
      'centerTimeSeconds': centerTimeSeconds,
      'durationSeconds': durationSeconds,
      'isPartialFrame': isPartialFrame,
      'features': features.toJson(),
      'peaks': peaks.map((peak) => peak.toJson()).toList(),
    };
  }
}
