import 'frequency_analysis_result.dart';
import 'wav_file_info.dart';

class RecordingFrequencyAnalysis {
  final WavFileInfo fileInfo;

  final int channelIndex;

  final String sourceChecksum;

  final DateTime analysisStartedAt;
  final DateTime analysisCompletedAt;

  final FrequencyAnalysisResult analysis;

  RecordingFrequencyAnalysis({
    required this.fileInfo,
    required this.channelIndex,
    required this.sourceChecksum,
    required this.analysisStartedAt,
    required this.analysisCompletedAt,
    required this.analysis,
  }) {
    if (channelIndex < 0 || channelIndex >= fileInfo.numChannels) {
      throw ArgumentError.value(
        channelIndex,
        'channelIndex',
      );
    }

    if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(sourceChecksum)) {
      throw ArgumentError(
        'Invalid source SHA-256 checksum.',
      );
    }

    if (analysisCompletedAt.isBefore(
      analysisStartedAt,
    )) {
      throw ArgumentError(
        'Invalid analysis timestamps.',
      );
    }

    if (analysis.sampleRate != fileInfo.sampleRate ||
        analysis.totalSamples != fileInfo.sampleFrameCount) {
      throw ArgumentError(
        'Analysis does not match source audio.',
      );
    }
  }

  int get sampleRate => fileInfo.sampleRate;

  int get numChannels => fileInfo.numChannels;

  int get bitsPerSample => fileInfo.bitsPerSample;

  int get totalSampleFrames => fileInfo.sampleFrameCount;

  double get durationSeconds => fileInfo.durationSeconds;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  Duration get processingDuration => analysisCompletedAt.difference(
        analysisStartedAt,
      );

  double? get processingSpeedRatio {
    final seconds = processingDuration.inMicroseconds / 1000000;

    if (seconds <= 0) {
      return null;
    }

    return durationSeconds / seconds;
  }

  Map<String, Object?> toJson({
    bool includeSpectrum = true,
    bool includeTemporalFrames = true,
  }) {
    return {
      'schemaVersion': 1,
      'analysisType': 'recording_frequency_analysis',
      'sourceChecksum': sourceChecksum.toLowerCase(),
      'sourceAudio': {
        'sampleRate': sampleRate,
        'numChannels': numChannels,
        'bitsPerSample': bitsPerSample,
        'codec': fileInfo.codec,
        'fileSizeBytes': fileInfo.fileSizeBytes,
        'totalSampleFrames': totalSampleFrames,
        'durationSeconds': durationSeconds,
      },
      'channelIndex': channelIndex,
      'analysisStartedAt': analysisStartedAt.toUtc().toIso8601String(),
      'analysisCompletedAt': analysisCompletedAt.toUtc().toIso8601String(),
      'processingDurationMicroseconds': processingDuration.inMicroseconds,
      'processingSpeedRatio': processingSpeedRatio,
      'analysis': analysis.toJson(
        includeSpectrum: includeSpectrum,
        includeTemporalFrames: includeTemporalFrames,
      ),
    };
  }
}
