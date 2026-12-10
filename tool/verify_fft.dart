// ignore_for_file: avoid_print

import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/core/audio/dsp/fft.dart';

void main() {
  const fft = FastFourierTransform();

  const sampleRate = 8192;
  const size = 8192;
  const frequency = 440.0;
  const amplitude = 0.5;

  final samples = List<double>.generate(
    size,
    (i) =>
        amplitude *
        math.sin(
          2 * math.pi * frequency * i / sampleRate,
        ),
  );

  final result = fft.forward(samples);

  var dominantBin = 0;
  var maximumMagnitude = 0.0;

  for (var i = 0; i < result.positiveFrequencyBinCount; i++) {
    final magnitude = result.magnitudeAt(i);

    if (magnitude > maximumMagnitude) {
      maximumMagnitude = magnitude;
      dominantBin = i;
    }
  }

  final dominantFrequency = result.frequencyAt(
    dominantBin,
    sampleRate: sampleRate,
  );

  final measuredAmplitude = 2 * maximumMagnitude / size;

  final reconstructed = fft.inverse(result);

  var maximumError = 0.0;
  var maximumImaginary = 0.0;

  for (var i = 0; i < size; i++) {
    maximumError = math.max(
      maximumError,
      (samples[i] - reconstructed.realAt(i)).abs(),
    );

    maximumImaginary = math.max(
      maximumImaginary,
      reconstructed.imaginaryAt(i).abs(),
    );
  }

  print('===== FFT VERIFICATION =====');
  print('Input frequency: $frequency Hz');
  print('Detected frequency: $dominantFrequency Hz');
  print('Expected amplitude: $amplitude');
  print('Measured amplitude: $measuredAmplitude');
  print('FFT size: ${result.length}');
  print(
    'Frequency bins: '
    '${result.positiveFrequencyBinCount}',
  );
  print(
    'Frequency spacing: '
    '${result.frequencyResolution(sampleRate)} Hz',
  );
  print('Maximum reconstruction error: $maximumError');
  print('Maximum imaginary residual: $maximumImaginary');

  if ((dominantFrequency - frequency).abs() > 1e-9 ||
      (measuredAmplitude - amplitude).abs() > 1e-9 ||
      maximumError > 1e-9 ||
      maximumImaginary > 1e-9) {
    throw StateError('FFT verification failed.');
  }

  print('FFT verification PASSED.');
}
