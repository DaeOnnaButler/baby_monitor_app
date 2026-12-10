import 'signal_comparison_metrics.dart';
import 'wav_file_info.dart';

class RecordingSignalComparison {
  static const int schemaVersion = 1;

  final WavFileInfo originalFileInfo;
  final WavFileInfo processedFileInfo;

  final String originalChecksum;
  final String processedChecksum;

  final SignalComparisonMetrics overallMetrics;

  final List<SignalComparisonMetrics> channelMetrics;

  final DateTime comparisonStartedAt;
  final DateTime comparisonCompletedAt;

  RecordingSignalComparison({
    required this.originalFileInfo,
    required this.processedFileInfo,
    required this.originalChecksum,
    required this.processedChecksum,
    required this.overallMetrics,
    required List<SignalComparisonMetrics> channelMetrics,
    required DateTime comparisonStartedAt,
    required DateTime comparisonCompletedAt,
  })  : channelMetrics = List.unmodifiable(channelMetrics),
        comparisonStartedAt = comparisonStartedAt.toUtc(),
        comparisonCompletedAt = comparisonCompletedAt.toUtc() {
    if (!originalFileInfo.hasAudioData || !processedFileInfo.hasAudioData) {
      throw ArgumentError(
        'Both recordings must contain audio.',
      );
    }

    if (originalFileInfo.sampleRate != processedFileInfo.sampleRate) {
      throw ArgumentError(
        'Recording sample rates must match.',
      );
    }

    if (originalFileInfo.numChannels != processedFileInfo.numChannels) {
      throw ArgumentError(
        'Recording channel counts must match.',
      );
    }

    if (originalFileInfo.sampleFrameCount !=
        processedFileInfo.sampleFrameCount) {
      throw ArgumentError(
        'Recording frame counts must match.',
      );
    }

    if (this.channelMetrics.length != numChannels) {
      throw ArgumentError(
        'Channel metrics do not match channel count.',
      );
    }

    if (overallMetrics.sampleCount != totalSampleCount) {
      throw ArgumentError(
        'Overall metrics sample count is incorrect.',
      );
    }

    for (final metrics in this.channelMetrics) {
      if (metrics.sampleCount != totalFrames) {
        throw ArgumentError(
          'Channel metrics sample count is incorrect.',
        );
      }
    }

    final checksumPattern = RegExp(r'^[a-fA-F0-9]{64}$');

    if (!checksumPattern.hasMatch(originalChecksum) ||
        !checksumPattern.hasMatch(processedChecksum)) {
      throw ArgumentError(
        'Invalid SHA-256 checksum.',
      );
    }

    if (this.comparisonCompletedAt.isBefore(
          this.comparisonStartedAt,
        )) {
      throw ArgumentError(
        'Invalid comparison timestamps.',
      );
    }
  }

  int get sampleRate => originalFileInfo.sampleRate;

  int get numChannels => originalFileInfo.numChannels;

  int get totalFrames => originalFileInfo.sampleFrameCount;

  int get totalSampleCount => totalFrames * numChannels;

  double get durationSeconds => totalFrames / sampleRate;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  bool get hasIdenticalSamples => overallMetrics.isIdentical;

  bool get hasIdenticalFiles =>
      originalChecksum.toLowerCase() == processedChecksum.toLowerCase();

  Duration get comparisonDuration => comparisonCompletedAt.difference(
        comparisonStartedAt,
      );

  SignalComparisonMetrics metricsForChannel(
    int channelIndex,
  ) {
    return channelMetrics[channelIndex];
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'comparisonMethod': 'aligned_pcm_samples',
      'sampleRate': sampleRate,
      'numChannels': numChannels,
      'totalFrames': totalFrames,
      'totalSampleCount': totalSampleCount,
      'durationSeconds': durationSeconds,
      'originalChecksum': originalChecksum,
      'processedChecksum': processedChecksum,
      'originalBitsPerSample': originalFileInfo.bitsPerSample,
      'processedBitsPerSample': processedFileInfo.bitsPerSample,
      'hasIdenticalSamples': hasIdenticalSamples,
      'hasIdenticalFiles': hasIdenticalFiles,
      'overallMetrics': overallMetrics.toJson(),
      'channelMetrics': [
        for (var i = 0; i < channelMetrics.length; i++)
          {
            'channelIndex': i,
            ...channelMetrics[i].toJson(),
          },
      ],
      'comparisonStartedAt': comparisonStartedAt.toIso8601String(),
      'comparisonCompletedAt': comparisonCompletedAt.toIso8601String(),
      'comparisonDurationMicroseconds': comparisonDuration.inMicroseconds,
    };
  }
}
