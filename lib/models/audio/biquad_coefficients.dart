import 'dart:math' as math;

class BiquadCoefficients {
  final double b0;
  final double b1;
  final double b2;

  final double a1;
  final double a2;

  BiquadCoefficients({
    required this.b0,
    required this.b1,
    required this.b2,
    required this.a1,
    required this.a2,
  }) {
    if (![b0, b1, b2, a1, a2].every(
      (value) => value.isFinite,
    )) {
      throw ArgumentError(
        'Filter coefficients must be finite.',
      );
    }

    if (!isStable) {
      throw ArgumentError(
        'Biquad filter coefficients are unstable.',
      );
    }
  }

  factory BiquadCoefficients.normalized({
    required double b0,
    required double b1,
    required double b2,
    required double a0,
    required double a1,
    required double a2,
  }) {
    if (!a0.isFinite || a0 == 0) {
      throw ArgumentError.value(
        a0,
        'a0',
        'Normalization coefficient must be '
            'finite and nonzero.',
      );
    }

    return BiquadCoefficients(
      b0: b0 / a0,
      b1: b1 / a0,
      b2: b2 / a0,
      a1: a1 / a0,
      a2: a2 / a0,
    );
  }

  factory BiquadCoefficients.identity() {
    return BiquadCoefficients(
      b0: 1,
      b1: 0,
      b2: 0,
      a1: 0,
      a2: 0,
    );
  }

  double get a0 => 1.0;

  double get poleRadius {
    final discriminant = a1 * a1 - 4 * a2;

    if (discriminant >= 0) {
      final root = math.sqrt(discriminant);

      final pole1 = (-a1 + root) / 2;
      final pole2 = (-a1 - root) / 2;

      return math.max(
        pole1.abs(),
        pole2.abs(),
      );
    }

    return math.sqrt(a2);
  }

  bool get isStable {
    return a2.abs() < 1 && 1 + a1 + a2 > 0 && 1 - a1 + a2 > 0;
  }

  bool get isIdentity => b0 == 1 && b1 == 0 && b2 == 0 && a1 == 0 && a2 == 0;

  /// Calculates the theoretical amplitude response
  /// at a selected frequency.
  double magnitudeAt({
    required double frequencyHz,
    required int sampleRate,
  }) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    final nyquist = sampleRate / 2.0;

    if (!frequencyHz.isFinite || frequencyHz < 0 || frequencyHz > nyquist) {
      throw ArgumentError.value(
        frequencyHz,
        'frequencyHz',
        'Frequency must be between zero '
            'and Nyquist.',
      );
    }

    final omega = 2 * math.pi * frequencyHz / sampleRate;

    final cos1 = math.cos(omega);
    final sin1 = math.sin(omega);

    final cos2 = math.cos(2 * omega);
    final sin2 = math.sin(2 * omega);

    final numeratorReal = b0 + b1 * cos1 + b2 * cos2;

    final numeratorImaginary = -b1 * sin1 - b2 * sin2;

    final denominatorReal = 1 + a1 * cos1 + a2 * cos2;

    final denominatorImaginary = -a1 * sin1 - a2 * sin2;

    final numeratorPower =
        numeratorReal * numeratorReal + numeratorImaginary * numeratorImaginary;

    final denominatorPower = denominatorReal * denominatorReal +
        denominatorImaginary * denominatorImaginary;

    if (denominatorPower <= 0) {
      throw StateError(
        'Undefined filter frequency response.',
      );
    }

    final magnitude = math.sqrt(
      numeratorPower / denominatorPower,
    );

    if (!magnitude.isFinite) {
      throw StateError(
        'Nonfinite filter frequency response.',
      );
    }

    return magnitude;
  }

  double magnitudeDbAt({
    required double frequencyHz,
    required int sampleRate,
    double floorDb = -160,
  }) {
    if (!floorDb.isFinite || floorDb >= 0) {
      throw ArgumentError.value(
        floorDb,
        'floorDb',
      );
    }

    final magnitude = magnitudeAt(
      frequencyHz: frequencyHz,
      sampleRate: sampleRate,
    );

    if (magnitude <= 0) {
      return floorDb;
    }

    final decibels = 20 * math.log(magnitude) / math.ln10;

    return math.max(floorDb, decibels);
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': 1,
      'b0': b0,
      'b1': b1,
      'b2': b2,
      'a0': a0,
      'a1': a1,
      'a2': a2,
    };
  }

  factory BiquadCoefficients.fromJson(
    Map<String, Object?> json,
  ) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException(
        'Unsupported biquad coefficient schema.',
      );
    }

    return BiquadCoefficients.normalized(
      b0: (json['b0'] as num).toDouble(),
      b1: (json['b1'] as num).toDouble(),
      b2: (json['b2'] as num).toDouble(),
      a0: (json['a0'] as num).toDouble(),
      a1: (json['a1'] as num).toDouble(),
      a2: (json['a2'] as num).toDouble(),
    );
  }
}
