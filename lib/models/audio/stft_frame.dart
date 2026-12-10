import 'dart:math' as math;

import 'fft_result.dart';
import 'stft_config.dart';

class StftFrame {
  final int frameIndex;
  final int startSample;
  final int validSampleCount;
  final int sampleRate;
  final StftConfig config;
  final FftResult spectrum;
  final double windowCoefficientSum;
  final double windowSquaredCoefficientSum;

  StftFrame({
    required this.frameIndex,
    required this.startSample,
    required this.validSampleCount,
    required this.sampleRate,
    required this.config,
    required this.spectrum,
    required this.windowCoefficientSum,
    required this.windowSquaredCoefficientSum,
  }) {
    if (frameIndex < 0 ||
        startSample < 0 ||
        sampleRate <= 0 ||
        validSampleCount <= 0 ||
        validSampleCount > config.windowSize ||
        spectrum.length != config.fftSize ||
        !windowCoefficientSum.isFinite ||
        windowCoefficientSum <= 0 ||
        !windowSquaredCoefficientSum.isFinite ||
        windowSquaredCoefficientSum <= 0) {
      throw ArgumentError('Invalid STFT frame.');
    }
  }

  int get frequencyBinCount => spectrum.positiveFrequencyBinCount;

  bool get isPartialFrame => validSampleCount < config.windowSize;

  double get startTimeSeconds => startSample / sampleRate;

  double get centerTimeSeconds =>
      (startSample + (config.windowSize - 1) / 2) / sampleRate;

  double get validEndTimeSeconds =>
      (startSample + validSampleCount) / sampleRate;

  double get frequencyResolution => sampleRate / config.fftSize;

  double frequencyAt(int bin) {
    return spectrum.frequencyAt(
      bin,
      sampleRate: sampleRate,
    );
  }

  double _oneSidedFactor(int bin) {
    if (bin < 0 || bin >= frequencyBinCount) {
      throw RangeError.range(
        bin,
        0,
        frequencyBinCount - 1,
      );
    }

    final isNyquist = config.fftSize.isEven && bin == config.fftSize ~/ 2;

    return bin == 0 || isNyquist ? 1.0 : 2.0;
  }

  /// Coherent-gain-corrected one-sided amplitude.
  double amplitudeAt(int bin) {
    return _oneSidedFactor(bin) *
        spectrum.magnitudeAt(bin) /
        windowCoefficientSum;
  }

  /// One-sided power spectral density in
  /// normalized amplitude squared per Hz.
  double powerSpectralDensityAt(int bin) {
    return _oneSidedFactor(bin) *
        spectrum.magnitudeSquaredAt(bin) /
        (sampleRate * windowSquaredCoefficientSum);
  }

  double amplitudeDbfsAt(
    int bin, {
    double floorDb = -120.0,
  }) {
    if (!floorDb.isFinite || floorDb >= 0) {
      throw ArgumentError.value(floorDb, 'floorDb');
    }

    final amplitude = amplitudeAt(bin);

    if (amplitude <= 0) return floorDb;

    return math.max(
      floorDb,
      20 * math.log(amplitude) / math.ln10,
    );
  }

  double phaseAt(int bin) {
    _oneSidedFactor(bin);
    return spectrum.phaseAt(bin);
  }
}
