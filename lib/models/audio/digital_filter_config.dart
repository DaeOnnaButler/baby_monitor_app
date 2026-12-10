import 'dart:math' as math;

import 'digital_filter_type.dart';

class DigitalFilterConfig {
  static const double butterworthQ = 0.7071067811865476;

  static const double defaultNotchQ = 30.0;

  static const double minimumQ = 0.1;
  static const double maximumQ = 1000.0;

  final DigitalFilterType type;

  final double? frequencyHz;

  final double? lowerFrequencyHz;
  final double? upperFrequencyHz;

  final double qualityFactor;

  DigitalFilterConfig({
    required this.type,
    this.frequencyHz,
    this.lowerFrequencyHz,
    this.upperFrequencyHz,
    required this.qualityFactor,
  }) {
    _validate();
  }

  factory DigitalFilterConfig.lowPass({
    required double cutoffHz,
    double qualityFactor = butterworthQ,
  }) {
    return DigitalFilterConfig(
      type: DigitalFilterType.lowPass,
      frequencyHz: cutoffHz,
      qualityFactor: qualityFactor,
    );
  }

  factory DigitalFilterConfig.highPass({
    required double cutoffHz,
    double qualityFactor = butterworthQ,
  }) {
    return DigitalFilterConfig(
      type: DigitalFilterType.highPass,
      frequencyHz: cutoffHz,
      qualityFactor: qualityFactor,
    );
  }

  factory DigitalFilterConfig.bandPass({
    required double lowerFrequencyHz,
    required double upperFrequencyHz,
  }) {
    _validatePositiveFrequency(
      lowerFrequencyHz,
      'lowerFrequencyHz',
    );

    _validatePositiveFrequency(
      upperFrequencyHz,
      'upperFrequencyHz',
    );

    if (upperFrequencyHz <= lowerFrequencyHz) {
      throw ArgumentError(
        'Upper frequency must exceed lower frequency.',
      );
    }

    final centerFrequency =
        math.sqrt(lowerFrequencyHz) * math.sqrt(upperFrequencyHz);

    final bandwidth = upperFrequencyHz - lowerFrequencyHz;

    final qualityFactor = centerFrequency / bandwidth;

    return DigitalFilterConfig(
      type: DigitalFilterType.bandPass,
      lowerFrequencyHz: lowerFrequencyHz,
      upperFrequencyHz: upperFrequencyHz,
      qualityFactor: qualityFactor,
    );
  }

  factory DigitalFilterConfig.notch({
    required double centerFrequencyHz,
    double qualityFactor = defaultNotchQ,
  }) {
    return DigitalFilterConfig(
      type: DigitalFilterType.notch,
      frequencyHz: centerFrequencyHz,
      qualityFactor: qualityFactor,
    );
  }

  static void _validatePositiveFrequency(
    double value,
    String name,
  ) {
    if (!value.isFinite || value <= 0) {
      throw ArgumentError.value(
        value,
        name,
        'Frequency must be finite and positive.',
      );
    }
  }

  void _validate() {
    if (!qualityFactor.isFinite ||
        qualityFactor < minimumQ ||
        qualityFactor > maximumQ) {
      throw ArgumentError.value(
        qualityFactor,
        'qualityFactor',
        'Quality factor must be between '
            '$minimumQ and $maximumQ.',
      );
    }

    if (type.requiresFrequencyRange) {
      if (frequencyHz != null ||
          lowerFrequencyHz == null ||
          upperFrequencyHz == null) {
        throw ArgumentError(
          'Band-pass filters require lower and '
          'upper frequencies only.',
        );
      }

      _validatePositiveFrequency(
        lowerFrequencyHz!,
        'lowerFrequencyHz',
      );

      _validatePositiveFrequency(
        upperFrequencyHz!,
        'upperFrequencyHz',
      );

      if (upperFrequencyHz! <= lowerFrequencyHz!) {
        throw ArgumentError(
          'Upper frequency must exceed lower frequency.',
        );
      }

      final expectedQ = centerFrequencyHz! / bandwidthHz!;

      if (!expectedQ.isFinite ||
          (qualityFactor - expectedQ).abs() > 1e-9 * math.max(1.0, expectedQ)) {
        throw ArgumentError(
          'Band-pass quality factor must match '
          'the specified frequency range.',
        );
      }
    } else {
      if (frequencyHz == null ||
          lowerFrequencyHz != null ||
          upperFrequencyHz != null) {
        throw ArgumentError(
          'This filter requires one frequency only.',
        );
      }

      _validatePositiveFrequency(
        frequencyHz!,
        'frequencyHz',
      );
    }
  }

  String get label => type.label;

  bool get isLowPass => type == DigitalFilterType.lowPass;

  bool get isHighPass => type == DigitalFilterType.highPass;

  bool get isBandPass => type == DigitalFilterType.bandPass;

  bool get isNotch => type == DigitalFilterType.notch;

  double? get cutoffFrequencyHz {
    if (isLowPass || isHighPass) {
      return frequencyHz;
    }

    return null;
  }

  double? get centerFrequencyHz {
    if (isBandPass) {
      return math.sqrt(lowerFrequencyHz!) * math.sqrt(upperFrequencyHz!);
    }

    if (isNotch) {
      return frequencyHz;
    }

    return null;
  }

  double? get bandwidthHz {
    if (isBandPass) {
      return upperFrequencyHz! - lowerFrequencyHz!;
    }

    if (isNotch) {
      return frequencyHz! / qualityFactor;
    }

    return null;
  }

  /// Checks whether the configuration can be used
  /// with a recording's actual sample rate.
  void validateForSampleRate(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
        'Sample rate must be positive.',
      );
    }

    final nyquist = sampleRate / 2.0;

    void validateFrequency(
      double frequency,
      String name,
    ) {
      if (frequency >= nyquist) {
        throw ArgumentError.value(
          frequency,
          name,
          'Frequency must be below the Nyquist '
          'frequency of $nyquist Hz.',
        );
      }
    }

    if (isBandPass) {
      validateFrequency(
        lowerFrequencyHz!,
        'lowerFrequencyHz',
      );

      validateFrequency(
        upperFrequencyHz!,
        'upperFrequencyHz',
      );
    } else {
      validateFrequency(
        frequencyHz!,
        'frequencyHz',
      );
    }
  }

  bool isCompatibleWithSampleRate(int sampleRate) {
    try {
      validateForSampleRate(sampleRate);
      return true;
    } on ArgumentError {
      return false;
    }
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': 1,
      'type': type.name,
      if (frequencyHz != null) 'frequencyHz': frequencyHz,
      if (lowerFrequencyHz != null) 'lowerFrequencyHz': lowerFrequencyHz,
      if (upperFrequencyHz != null) 'upperFrequencyHz': upperFrequencyHz,
      'qualityFactor': qualityFactor,
    };
  }

  factory DigitalFilterConfig.fromJson(
    Map<String, Object?> json,
  ) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException(
        'Unsupported digital filter schema version.',
      );
    }

    return DigitalFilterConfig(
      type: DigitalFilterTypeResolver.fromValue(
        json['type'] as String,
      ),
      frequencyHz: (json['frequencyHz'] as num?)?.toDouble(),
      lowerFrequencyHz: (json['lowerFrequencyHz'] as num?)?.toDouble(),
      upperFrequencyHz: (json['upperFrequencyHz'] as num?)?.toDouble(),
      qualityFactor: (json['qualityFactor'] as num).toDouble(),
    );
  }
}
