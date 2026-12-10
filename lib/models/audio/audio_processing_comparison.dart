import 'processed_audio_result.dart';
import 'recording_signal_comparison.dart';
import 'recording_spectral_comparison.dart';

/// Consolidated comparison of a completed
/// audio processing experiment.
///
/// Combines processing provenance, sample-level
/// statistics, and optional spectral comparisons.
class AudioProcessingComparison {
  static const int schemaVersion = 1;

  final ProcessedAudioResult processingResult;

  final RecordingSignalComparison signalComparison;

  final List<RecordingSpectralComparison> spectralComparisons;

  final DateTime comparisonStartedAt;

  final DateTime comparisonCompletedAt;

  AudioProcessingComparison({
    required this.processingResult,
    required this.signalComparison,
    required List<RecordingSpectralComparison> spectralComparisons,
    required DateTime comparisonStartedAt,
    required DateTime comparisonCompletedAt,
  })  : spectralComparisons = List.unmodifiable(spectralComparisons),
        comparisonStartedAt = comparisonStartedAt.toUtc(),
        comparisonCompletedAt = comparisonCompletedAt.toUtc() {
    _validate();
  }

  static bool _checksumsMatch(
    String first,
    String second,
  ) {
    return first.toLowerCase() == second.toLowerCase();
  }

  void _validate() {
    if (!_checksumsMatch(
          processingResult.sourceChecksum,
          signalComparison.originalChecksum,
        ) ||
        !_checksumsMatch(
          processingResult.outputChecksum,
          signalComparison.processedChecksum,
        )) {
      throw ArgumentError(
        'Signal comparison checksums do not '
        'match the processing result.',
      );
    }

    if (signalComparison.sampleRate != sampleRate ||
        signalComparison.numChannels != numChannels ||
        signalComparison.totalFrames != totalFrames) {
      throw ArgumentError(
        'Signal comparison audio properties '
        'do not match the processing result.',
      );
    }

    final channelIndices = <int>{};

    for (final comparison in spectralComparisons) {
      if (!_checksumsMatch(
            processingResult.sourceChecksum,
            comparison.original.sourceChecksum,
          ) ||
          !_checksumsMatch(
            processingResult.outputChecksum,
            comparison.processed.sourceChecksum,
          )) {
        throw ArgumentError(
          'Spectral comparison checksums do not '
          'match the processing result.',
        );
      }

      if (comparison.sampleRate != sampleRate ||
          comparison.original.numChannels != numChannels ||
          comparison.original.totalSampleFrames != totalFrames) {
        throw ArgumentError(
          'Spectral comparison audio properties '
          'do not match the processing result.',
        );
      }

      if (comparison.channelIndex < 0 ||
          comparison.channelIndex >= numChannels) {
        throw ArgumentError(
          'Invalid spectral comparison channel.',
        );
      }

      if (!channelIndices.add(
        comparison.channelIndex,
      )) {
        throw ArgumentError(
          'Duplicate spectral comparison channel.',
        );
      }
    }

    if (comparisonCompletedAt.isBefore(
      comparisonStartedAt,
    )) {
      throw ArgumentError(
        'Invalid comparison timestamps.',
      );
    }
  }

  String get processingId => processingResult.processingId;

  String? get sourceRecordingId => processingResult.sourceRecordingId;

  int get sampleRate => processingResult.sampleRate;

  int get numChannels => processingResult.numChannels;

  int get totalFrames => processingResult.totalFrames;

  double get durationSeconds => processingResult.durationSeconds;

  bool get hasSpectralComparisons => spectralComparisons.isNotEmpty;

  int get comparedSpectralChannelCount => spectralComparisons.length;

  bool get hasCompleteSpectralComparison =>
      comparedSpectralChannelCount == numChannels;

  bool get hasIdenticalSamples => signalComparison.hasIdenticalSamples;

  bool get hasIdenticalFiles => signalComparison.hasIdenticalFiles;

  bool get hasEncodingWarnings => processingResult.hasEncodingWarnings;

  double? get rmsGainDb => signalComparison.overallMetrics.rmsGainDb;

  double? get rmsReductionPercentage =>
      signalComparison.overallMetrics.rmsReductionPercentage;

  double? get relativeResidualPowerPercentage =>
      signalComparison.overallMetrics.relativeResidualPowerPercentage;

  double? get pearsonCorrelation =>
      signalComparison.overallMetrics.pearsonCorrelation;

  double? get cosineSimilarity =>
      signalComparison.overallMetrics.cosineSimilarity;

  Duration get comparisonDuration => comparisonCompletedAt.difference(
        comparisonStartedAt,
      );

  RecordingSpectralComparison? spectralComparisonForChannel(
    int channelIndex,
  ) {
    for (final comparison in spectralComparisons) {
      if (comparison.channelIndex == channelIndex) {
        return comparison;
      }
    }

    return null;
  }

  List<int> get comparedSpectralChannels => List.unmodifiable(
        spectralComparisons.map(
          (comparison) => comparison.channelIndex,
        ),
      );

  List<int> get missingSpectralChannels {
    final compared = comparedSpectralChannels.toSet();

    return List.unmodifiable([
      for (var i = 0; i < numChannels; i++)
        if (!compared.contains(i)) i,
    ]);
  }

  Map<String, Object?> toJson({
    bool includeLocalPaths = false,
    bool includeFullSpectralAnalysis = false,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'processingId': processingId,
      'sourceRecordingId': sourceRecordingId,
      'sampleRate': sampleRate,
      'numChannels': numChannels,
      'totalFrames': totalFrames,
      'durationSeconds': durationSeconds,
      'processingResult': processingResult.toJson(
        includeLocalPaths: includeLocalPaths,
      ),
      'signalComparison': signalComparison.toJson(),
      'spectralComparisons': [
        for (final comparison in spectralComparisons)
          {
            ...comparison.toJson(),
            if (includeFullSpectralAnalysis)
              'originalAnalysis': comparison.original.toJson(),
            if (includeFullSpectralAnalysis)
              'processedAnalysis': comparison.processed.toJson(),
          },
      ],
      'summary': {
        'hasIdenticalSamples': hasIdenticalSamples,
        'hasIdenticalFiles': hasIdenticalFiles,
        'hasEncodingWarnings': hasEncodingWarnings,
        'hasSpectralComparisons': hasSpectralComparisons,
        'hasCompleteSpectralComparison': hasCompleteSpectralComparison,
        'comparedSpectralChannels': comparedSpectralChannels,
        'missingSpectralChannels': missingSpectralChannels,
        'rmsGainDb': rmsGainDb,
        'rmsReductionPercentage': rmsReductionPercentage,
        'relativeResidualPowerPercentage': relativeResidualPowerPercentage,
        'pearsonCorrelation': pearsonCorrelation,
        'cosineSimilarity': cosineSimilarity,
      },
      'comparisonStartedAt': comparisonStartedAt.toIso8601String(),
      'comparisonCompletedAt': comparisonCompletedAt.toIso8601String(),
      'comparisonDurationMicroseconds': comparisonDuration.inMicroseconds,
    };
  }
}
