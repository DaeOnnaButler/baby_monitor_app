import 'dart:typed_data';

import '../../../models/audio/stft_config.dart';
import '../../../models/audio/stft_frame.dart';
import 'fft.dart';
import 'window_function.dart';

class StreamingStft {
  final FastFourierTransform fft;
  final WindowFunction windowFunction;

  const StreamingStft({
    this.fft = const FastFourierTransform(),
    this.windowFunction = const WindowFunction(),
  });

  Stream<StftFrame> analyze(
    Stream<List<double>> sampleBlocks, {
    required int sampleRate,
    required StftConfig config,
    bool padEnd = true,
  }) async* {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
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

    final buffer = Float64List(config.windowSize);

    var bufferedSamples = 0;
    var frameIndex = 0;
    var startSample = 0;
    var totalReceived = 0;
    var lastFullFrameEnd = 0;

    StftFrame createFrame(int validSampleCount) {
      final windowed = Float64List(config.windowSize);

      for (var i = 0; i < validSampleCount; i++) {
        windowed[i] = buffer[i] * coefficients[i];
      }

      return StftFrame(
        frameIndex: frameIndex,
        startSample: startSample,
        validSampleCount: validSampleCount,
        sampleRate: sampleRate,
        config: config,
        spectrum: fft.forward(
          windowed,
          fftSize: config.fftSize,
        ),
        windowCoefficientSum: coefficientSum,
        windowSquaredCoefficientSum: squaredCoefficientSum,
      );
    }

    await for (final block in sampleBlocks) {
      for (final sample in block) {
        if (!sample.isFinite) {
          throw ArgumentError(
            'Input samples must be finite.',
          );
        }

        buffer[bufferedSamples++] = sample;
        totalReceived++;

        if (bufferedSamples == config.windowSize) {
          yield createFrame(config.windowSize);

          lastFullFrameEnd = totalReceived;

          final overlap = config.windowSize - config.hopSize;

          for (var i = 0; i < overlap; i++) {
            buffer[i] = buffer[i + config.hopSize];
          }

          bufferedSamples = overlap;
          startSample += config.hopSize;
          frameIndex++;
        }
      }
    }

    if (padEnd && bufferedSamples > 0 && totalReceived > lastFullFrameEnd) {
      yield createFrame(bufferedSamples);
    }
  }
}
