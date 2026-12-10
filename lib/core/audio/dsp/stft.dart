import 'dart:math' as math;
import 'dart:typed_data';

import '../../../models/audio/stft_config.dart';
import '../../../models/audio/stft_frame.dart';
import 'fft.dart';
import 'window_function.dart';

class ShortTimeFourierTransform {
  final FastFourierTransform fft;
  final WindowFunction windowFunction;

  const ShortTimeFourierTransform({
    this.fft = const FastFourierTransform(),
    this.windowFunction = const WindowFunction(),
  });

  Iterable<StftFrame> analyze(
    List<double> samples, {
    required int sampleRate,
    required StftConfig config,
    bool padEnd = true,
  }) sync* {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    if (samples.isEmpty) return;

    if (samples.any((value) => !value.isFinite)) {
      throw ArgumentError(
        'Input samples must be finite.',
      );
    }

    final coefficients = windowFunction.generate(
      length: config.windowSize,
      type: config.windowType,
      convention: config.windowConvention,
    );

    final coefficientSum = coefficients.fold<double>(
      0.0,
      (sum, value) => sum + value,
    );

    final squaredCoefficientSum = coefficients.fold<double>(
      0.0,
      (sum, value) => sum + value * value,
    );

    if (coefficientSum <= 1e-15 || squaredCoefficientSum <= 1e-15) {
      throw ArgumentError(
        'Window has insufficient normalization gain.',
      );
    }

    var frameIndex = 0;
    var startSample = 0;

    while (startSample < samples.length) {
      final remaining = samples.length - startSample;

      if (!padEnd && remaining < config.windowSize) {
        break;
      }

      final validSampleCount = math.min(
        remaining,
        config.windowSize,
      );

      final windowed = Float64List(config.windowSize);

      for (var i = 0; i < validSampleCount; i++) {
        windowed[i] = samples[startSample + i] * coefficients[i];
      }

      final spectrum = fft.forward(
        windowed,
        fftSize: config.fftSize,
      );

      yield StftFrame(
        frameIndex: frameIndex,
        startSample: startSample,
        validSampleCount: validSampleCount,
        sampleRate: sampleRate,
        config: config,
        spectrum: spectrum,
        windowCoefficientSum: coefficientSum,
        windowSquaredCoefficientSum: squaredCoefficientSum,
      );

      // Stop once a frame reaches the end of the input.
      if (startSample + config.windowSize >= samples.length) {
        break;
      }

      frameIndex++;
      startSample += config.hopSize;
    }
  }
}
