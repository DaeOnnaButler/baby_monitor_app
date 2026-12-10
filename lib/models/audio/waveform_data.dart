/// Amplitude statistics for one interval of audio.
class WaveformPoint {
  final int startFrame;
  final int frameCount;
  final double minimum;
  final double maximum;
  final double rms;

  WaveformPoint({
    required this.startFrame,
    required this.frameCount,
    required this.minimum,
    required this.maximum,
    required this.rms,
  }) {
    if (startFrame < 0 || frameCount <= 0) {
      throw ArgumentError('Invalid waveform frame range.');
    }

    if (!minimum.isFinite ||
        !maximum.isFinite ||
        !rms.isFinite ||
        minimum < -1 ||
        maximum > 1 ||
        minimum > maximum ||
        rms < 0 ||
        rms > 1) {
      throw ArgumentError('Invalid waveform amplitudes.');
    }
  }

  int get endFrameExclusive => startFrame + frameCount;

  double get peakAmplitude =>
      minimum.abs() > maximum.abs() ? minimum.abs() : maximum.abs();

  double get peakToPeakAmplitude => maximum - minimum;
}

/// Compact representation of a measured audio waveform.
///
/// Each waveform represents one original audio channel.
class WaveformData {
  final int sampleRate;
  final int numChannels;
  final int channelIndex;
  final int totalFrames;

  final List<WaveformPoint> points;

  WaveformData({
    required this.sampleRate,
    required this.numChannels,
    required this.channelIndex,
    required this.totalFrames,
    required List<WaveformPoint> points,
  }) : points = List.unmodifiable(points) {
    if (sampleRate <= 0 ||
        numChannels <= 0 ||
        totalFrames < 0 ||
        channelIndex < 0 ||
        channelIndex >= numChannels) {
      throw ArgumentError('Invalid waveform properties.');
    }

    var expectedFrame = 0;

    for (final point in this.points) {
      if (point.startFrame != expectedFrame) {
        throw ArgumentError(
          'Waveform intervals must be contiguous.',
        );
      }

      expectedFrame = point.endFrameExclusive;
    }

    if (expectedFrame != totalFrames) {
      throw ArgumentError(
        'Waveform does not cover the complete recording.',
      );
    }
  }

  int get pointCount => points.length;

  bool get isEmpty => points.isEmpty;

  bool get hasData => points.isNotEmpty;

  double get durationSeconds => totalFrames / sampleRate;

  Duration get duration => Duration(
        microseconds:
            (durationSeconds * Duration.microsecondsPerSecond).round(),
      );

  double get peakAmplitude {
    var peak = 0.0;

    for (final point in points) {
      if (point.peakAmplitude > peak) {
        peak = point.peakAmplitude;
      }
    }

    return peak;
  }

  double startTimeFor(WaveformPoint point) => point.startFrame / sampleRate;

  double endTimeFor(WaveformPoint point) =>
      point.endFrameExclusive / sampleRate;
}
