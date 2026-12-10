import 'biquad_coefficients.dart';
import 'filter_pipeline_config.dart';
import 'wav_output_config.dart';

/// Documents the exact configuration and coefficients
/// used during a digital audio filtering experiment.
class AudioFilterProvenance {
  static const int schemaVersion = 1;

  static const String currentAlgorithmVersion = 'soundscope-biquad-cascade-v1';

  final String algorithmVersion;

  final FilterPipelineConfig pipelineConfig;

  final WavOutputConfig outputConfig;

  final int sampleRate;

  final int numChannels;

  final int framesPerChunk;

  final List<BiquadCoefficients> coefficients;

  final DateTime processingStartedAt;

  final DateTime processingCompletedAt;

  AudioFilterProvenance({
    this.algorithmVersion = currentAlgorithmVersion,
    required this.pipelineConfig,
    required this.outputConfig,
    required this.sampleRate,
    required this.numChannels,
    required this.framesPerChunk,
    required List<BiquadCoefficients> coefficients,
    required DateTime processingStartedAt,
    required DateTime processingCompletedAt,
  })  : coefficients = List.unmodifiable(coefficients),
        processingStartedAt = processingStartedAt.toUtc(),
        processingCompletedAt = processingCompletedAt.toUtc() {
    if (algorithmVersion.trim().isEmpty) {
      throw ArgumentError(
        'Algorithm version cannot be empty.',
      );
    }

    if (sampleRate <= 0) {
      throw ArgumentError(
        'Sample rate must be positive.',
      );
    }

    if (numChannels <= 0) {
      throw ArgumentError(
        'Channel count must be positive.',
      );
    }

    if (framesPerChunk <= 0) {
      throw ArgumentError(
        'Frames per chunk must be positive.',
      );
    }

    if (this.processingCompletedAt.isBefore(
          this.processingStartedAt,
        )) {
      throw ArgumentError(
        'Processing completion cannot precede '
        'processing start.',
      );
    }

    pipelineConfig.validateForSampleRate(sampleRate);

    if (this.coefficients.length != pipelineConfig.filterCount) {
      throw ArgumentError(
        'Coefficient count does not match '
        'the filter pipeline.',
      );
    }

    if (!this.coefficients.every(
          (section) => section.isStable,
        )) {
      throw ArgumentError(
        'All filter sections must be stable.',
      );
    }
  }

  int get filterCount => coefficients.length;

  int get nominalFilterOrder => filterCount * 2;

  bool get isIdentityPipeline => coefficients.every(
        (section) => section.isIdentity,
      );

  Duration get processingDuration => processingCompletedAt.difference(
        processingStartedAt,
      );

  double get processingDurationSeconds =>
      processingDuration.inMicroseconds / 1000000;

  double get chunkDurationSeconds => framesPerChunk / sampleRate;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'algorithmVersion': algorithmVersion,
      'processingMethod': 'causal_iir_sos',
      'filterStructure': 'transposed_direct_form_ii',
      'channelProcessing': 'independent',
      'initialFilterState': 'zero',
      'automaticNormalization': false,
      'sampleRate': sampleRate,
      'numChannels': numChannels,
      'framesPerChunk': framesPerChunk,
      'filterCount': filterCount,
      'nominalFilterOrder': nominalFilterOrder,
      'isIdentityPipeline': isIdentityPipeline,
      'pipelineConfig': pipelineConfig.toJson(),
      'outputConfig': outputConfig.toJson(),
      'coefficients': coefficients.map((section) => section.toJson()).toList(),
      'processingStartedAt': processingStartedAt.toIso8601String(),
      'processingCompletedAt': processingCompletedAt.toIso8601String(),
      'processingDurationMicroseconds': processingDuration.inMicroseconds,
    };
  }

  factory AudioFilterProvenance.fromJson(
    Map<String, Object?> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw const FormatException(
        'Unsupported audio filter provenance schema.',
      );
    }

    final rawCoefficients = json['coefficients'];

    if (rawCoefficients is! List) {
      throw const FormatException(
        'Filter coefficients must be a list.',
      );
    }

    return AudioFilterProvenance(
      algorithmVersion: json['algorithmVersion'] as String,
      pipelineConfig: FilterPipelineConfig.fromJson(
        Map<String, Object?>.from(
          json['pipelineConfig'] as Map,
        ),
      ),
      outputConfig: WavOutputConfig.fromJson(
        Map<String, Object?>.from(
          json['outputConfig'] as Map,
        ),
      ),
      sampleRate: json['sampleRate'] as int,
      numChannels: json['numChannels'] as int,
      framesPerChunk: json['framesPerChunk'] as int,
      coefficients: rawCoefficients.map((item) {
        return BiquadCoefficients.fromJson(
          Map<String, Object?>.from(item as Map),
        );
      }).toList(),
      processingStartedAt: DateTime.parse(
        json['processingStartedAt'] as String,
      ),
      processingCompletedAt: DateTime.parse(
        json['processingCompletedAt'] as String,
      ),
    );
  }
}
