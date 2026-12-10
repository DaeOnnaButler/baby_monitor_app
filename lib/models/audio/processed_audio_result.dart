import 'dart:math' as math;

import 'audio_filter_provenance.dart';
import 'audio_filter_statistics.dart';
import 'wav_file_info.dart';

/// Represents a completed audio filtering experiment.
///
/// The original and processed files remain separate.
/// Signal statistics describe the filtered samples
/// before integer PCM encoding.
class ProcessedAudioResult {
  static const int schemaVersion = 1;

  final String processingId;

  final String? sourceRecordingId;

  final String sourcePath;

  final String outputPath;

  final String sourceChecksum;

  final String outputChecksum;

  final WavFileInfo sourceFileInfo;

  final WavFileInfo outputFileInfo;

  final AudioFilterProvenance provenance;

  final AudioFilterStatistics statistics;

  final int clippedSampleCount;

  final int saturatedSampleCount;

  ProcessedAudioResult({
    required this.processingId,
    this.sourceRecordingId,
    required this.sourcePath,
    required this.outputPath,
    required String sourceChecksum,
    required String outputChecksum,
    required this.sourceFileInfo,
    required this.outputFileInfo,
    required this.provenance,
    required this.statistics,
    required this.clippedSampleCount,
    required this.saturatedSampleCount,
  })  : sourceChecksum = sourceChecksum.toLowerCase(),
        outputChecksum = outputChecksum.toLowerCase() {
    if (processingId.trim().isEmpty) {
      throw ArgumentError(
        'Processing ID cannot be empty.',
      );
    }

    if (sourceRecordingId != null && sourceRecordingId!.trim().isEmpty) {
      throw ArgumentError(
        'Source recording ID cannot be empty.',
      );
    }

    if (sourcePath.trim().isEmpty || outputPath.trim().isEmpty) {
      throw ArgumentError(
        'Audio paths cannot be empty.',
      );
    }

    if (sourcePath == outputPath) {
      throw ArgumentError(
        'Source and output paths must be different.',
      );
    }

    _validateChecksum(
      this.sourceChecksum,
      'sourceChecksum',
    );

    _validateChecksum(
      this.outputChecksum,
      'outputChecksum',
    );

    if (!sourceFileInfo.hasAudioData || !outputFileInfo.hasAudioData) {
      throw ArgumentError(
        'Source and output must contain audio.',
      );
    }

    if (sourceFileInfo.sampleRate != outputFileInfo.sampleRate) {
      throw ArgumentError(
        'Output sample rate differs from source.',
      );
    }

    if (sourceFileInfo.numChannels != outputFileInfo.numChannels) {
      throw ArgumentError(
        'Output channel count differs from source.',
      );
    }

    if (sourceFileInfo.sampleFrameCount != outputFileInfo.sampleFrameCount) {
      throw ArgumentError(
        'Output frame count differs from source.',
      );
    }

    if (provenance.sampleRate != sampleRate ||
        provenance.numChannels != numChannels) {
      throw ArgumentError(
        'Provenance does not match audio properties.',
      );
    }

    if (outputFileInfo.bitsPerSample != provenance.outputConfig.bitsPerSample) {
      throw ArgumentError(
        'Output bit depth does not match '
        'the requested configuration.',
      );
    }

    if (statistics.sampleCount != totalSampleCount) {
      throw ArgumentError(
        'Statistics sample count does not '
        'match the recording.',
      );
    }

    if (clippedSampleCount < 0 ||
        clippedSampleCount > totalSampleCount ||
        saturatedSampleCount < 0 ||
        saturatedSampleCount > totalSampleCount) {
      throw ArgumentError(
        'Invalid output encoding sample counts.',
      );
    }

    if (clippedSampleCount != statistics.outputOverRangeSampleCount) {
      throw ArgumentError(
        'Clipping count does not match '
        'the over-range sample count.',
      );
    }

    if (!provenance.outputConfig.allowsClipping && clippedSampleCount != 0) {
      throw ArgumentError(
        'Clipping occurred under the reject policy.',
      );
    }
  }

  static void _validateChecksum(
    String checksum,
    String fieldName,
  ) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(checksum)) {
      throw ArgumentError.value(
        checksum,
        fieldName,
        'Expected a SHA-256 checksum.',
      );
    }
  }

  int get sampleRate => sourceFileInfo.sampleRate;

  int get numChannels => sourceFileInfo.numChannels;

  int get sourceBitsPerSample => sourceFileInfo.bitsPerSample;

  int get outputBitsPerSample => outputFileInfo.bitsPerSample;

  int get totalFrames => sourceFileInfo.sampleFrameCount;

  int get totalSampleCount => totalFrames * numChannels;

  double get durationSeconds => totalFrames / sampleRate;

  int get sourceFileSizeBytes => sourceFileInfo.fileSizeBytes;

  int get outputFileSizeBytes => outputFileInfo.fileSizeBytes;

  int get combinedFileSizeBytes => sourceFileSizeBytes + outputFileSizeBytes;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  bool get hasSourceRecording => sourceRecordingId != null;

  bool get hasClipping => clippedSampleCount > 0;

  bool get hasEncodingSaturation => saturatedSampleCount > 0;

  bool get hasEncodingWarnings => hasClipping || hasEncodingSaturation;

  bool get hasIdenticalFileChecksums => sourceChecksum == outputChecksum;

  double get clippedSamplePercentage =>
      totalSampleCount == 0 ? 0 : 100 * clippedSampleCount / totalSampleCount;

  double get saturatedSamplePercentage =>
      totalSampleCount == 0 ? 0 : 100 * saturatedSampleCount / totalSampleCount;

  Duration get processingDuration => provenance.processingDuration;

  double? get processingSpeedRatio {
    final seconds = provenance.processingDurationSeconds;

    if (seconds <= 0) {
      return null;
    }

    return durationSeconds / seconds;
  }

  double? get outputPeakDbfs {
    if (statistics.outputPeak <= 0) {
      return null;
    }

    return 20 * math.log(statistics.outputPeak) / math.ln10;
  }

  double? get inputPeakDbfs {
    if (statistics.inputPeak <= 0) {
      return null;
    }

    return 20 * math.log(statistics.inputPeak) / math.ln10;
  }

  Map<String, Object?> _fileInfoToJson(
    WavFileInfo info,
  ) {
    return {
      'audioFormatCode': info.audioFormatCode,
      'codec': info.codec,
      'sampleRate': info.sampleRate,
      'numChannels': info.numChannels,
      'bitsPerSample': info.bitsPerSample,
      'byteRate': info.byteRate,
      'blockAlign': info.blockAlign,
      'dataOffset': info.dataOffset,
      'dataSizeBytes': info.dataSizeBytes,
      'fileSizeBytes': info.fileSizeBytes,
      'sampleFrameCount': info.sampleFrameCount,
      'durationSeconds': info.durationSeconds,
    };
  }

  /// Local paths are excluded by default so that
  /// exported research metadata does not expose
  /// unnecessary device directory information.
  Map<String, Object?> toJson({
    bool includeLocalPaths = false,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'processingId': processingId,
      if (sourceRecordingId != null) 'sourceRecordingId': sourceRecordingId,
      'sourceAudio': {
        if (includeLocalPaths) 'path': sourcePath,
        'sha256Checksum': sourceChecksum,
        ..._fileInfoToJson(sourceFileInfo),
      },
      'processedAudio': {
        if (includeLocalPaths) 'path': outputPath,
        'sha256Checksum': outputChecksum,
        ..._fileInfoToJson(outputFileInfo),
      },
      'provenance': provenance.toJson(),
      'preEncodingStatistics': statistics.toJson(),
      'encodingStatistics': {
        'clippedSampleCount': clippedSampleCount,
        'clippedSamplePercentage': clippedSamplePercentage,
        'saturatedSampleCount': saturatedSampleCount,
        'saturatedSamplePercentage': saturatedSamplePercentage,
        'hasEncodingWarnings': hasEncodingWarnings,
      },
      'comparison': {
        'inputPeakDbfs': inputPeakDbfs,
        'outputPeakDbfs': outputPeakDbfs,
        'rmsGainDb': statistics.rmsGainDb,
        'rmsReductionPercentage': statistics.rmsReductionPercentage,
        'hasIdenticalFileChecksums': hasIdenticalFileChecksums,
      },
      'performance': {
        'processingDurationMicroseconds': processingDuration.inMicroseconds,
        'processingSpeedRatio': processingSpeedRatio,
      },
    };
  }
}
