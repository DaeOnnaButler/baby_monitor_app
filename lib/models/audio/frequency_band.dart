/// Represents a frequency interval in Hertz.
///
/// The lower boundary is inclusive and the upper
/// boundary is exclusive.
class FrequencyBand {
  final String id;
  final String label;
  final double minimumHz;
  final double maximumHz;

  FrequencyBand({
    required this.id,
    required this.label,
    required this.minimumHz,
    required this.maximumHz,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError('Frequency band ID cannot be empty.');
    }

    if (label.trim().isEmpty) {
      throw ArgumentError('Frequency band label cannot be empty.');
    }

    if (!minimumHz.isFinite || minimumHz < 0) {
      throw ArgumentError.value(
        minimumHz,
        'minimumHz',
      );
    }

    if (!maximumHz.isFinite || maximumHz <= minimumHz) {
      throw ArgumentError.value(
        maximumHz,
        'maximumHz',
      );
    }
  }

  double get bandwidthHz => maximumHz - minimumHz;

  double get centerFrequencyHz => minimumHz + bandwidthHz / 2;

  bool contains(double frequencyHz) {
    return frequencyHz.isFinite &&
        frequencyHz >= minimumHz &&
        frequencyHz < maximumHz;
  }

  bool overlaps(FrequencyBand other) {
    return minimumHz < other.maximumHz && maximumHz > other.minimumHz;
  }

  bool isWithinNyquist(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    return maximumHz <= sampleRate / 2;
  }

  FrequencyBand? clipToNyquist(int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    final nyquist = sampleRate / 2;

    if (minimumHz >= nyquist) {
      return null;
    }

    if (maximumHz <= nyquist) {
      return this;
    }

    return FrequencyBand(
      id: id,
      label: label,
      minimumHz: minimumHz,
      maximumHz: nyquist,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'label': label,
      'minimumHz': minimumHz,
      'maximumHz': maximumHz,
    };
  }

  factory FrequencyBand.fromJson(
    Map<String, Object?> json,
  ) {
    return FrequencyBand(
      id: json['id'] as String,
      label: json['label'] as String,
      minimumHz: (json['minimumHz'] as num).toDouble(),
      maximumHz: (json['maximumHz'] as num).toDouble(),
    );
  }
}
