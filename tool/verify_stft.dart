// ignore_for_file: avoid_print

import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/core/audio/dsp/stft.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_frame.dart';

int dominantBin(StftFrame frame) {
  var bestBin = 0;
  var bestAmplitude = 0.0;

  for (var bin = 0; bin < frame.frequencyBinCount; bin++) {
    final amplitude = frame.amplitudeAt(bin);

    if (amplitude > bestAmplitude) {
      bestAmplitude = amplitude;
      bestBin = bin;
    }
  }

  return bestBin;
}

void main() {
  const stft = ShortTimeFourierTransform();

  const sampleRate = 8192;
  const amplitude = 0.5;
  const frequencies = [440.0, 880.0, 1320.0];

  final config = StftConfig(
    fftSize: 2048,
    windowSize: 2048,
    hopSize: 512,
  );

  final samples = List<double>.generate(
    sampleRate * frequencies.length,
    (i) {
      final segment = i ~/ sampleRate;
      final frequency = frequencies[segment];

      return amplitude *
          math.sin(
            2 * math.pi * frequency * i / sampleRate,
          );
    },
  );

  final frames = stft
      .analyze(
        samples,
        sampleRate: sampleRate,
        config: config,
      )
      .toList();

  print('===== STFT VERIFICATION =====');
  print('Sample rate: $sampleRate Hz');
  print('Input samples: ${samples.length}');
  print('FFT size: ${config.fftSize}');
  print('Hop size: ${config.hopSize}');
  print('Overlap: ${config.overlapPercentage}%');
  print('Total frames: ${frames.length}');
  print(
    'Frequency spacing: '
    '${config.frequencyResolution(sampleRate)} Hz',
  );

  if (frames.length != 45) {
    throw StateError('Unexpected STFT frame count.');
  }

  for (var i = 0; i < frames.length; i++) {
    if (frames[i].frameIndex != i ||
        frames[i].startSample != i * config.hopSize) {
      throw StateError('Incorrect frame positioning.');
    }
  }

  for (var segment = 0; segment < frequencies.length; segment++) {
    final expectedFrequency = frequencies[segment];

    final frame = frames.firstWhere(
      (frame) =>
          frame.startTimeSeconds >= segment + 0.25 &&
          frame.validEndTimeSeconds <= segment + 0.75,
    );

    final bin = dominantBin(frame);
    final measuredFrequency = frame.frequencyAt(bin);
    final measuredAmplitude = frame.amplitudeAt(bin);

    print('');
    print('Segment ${segment + 1}');
    print('Expected frequency: $expectedFrequency Hz');
    print('Measured frequency: $measuredFrequency Hz');
    print('Measured amplitude: $measuredAmplitude');
    print('Amplitude: ${frame.amplitudeDbfsAt(bin)} dBFS');

    if ((measuredFrequency - expectedFrequency).abs() > 1e-9 ||
        (measuredAmplitude - amplitude).abs() > 1e-9) {
      throw StateError(
        'Frequency or amplitude verification failed.',
      );
    }
  }

  final shortSignal = List<double>.filled(1000, 0.0);

  final padded = stft
      .analyze(
        shortSignal,
        sampleRate: sampleRate,
        config: config,
      )
      .toList();

  if (padded.length != 1 ||
      !padded.first.isPartialFrame ||
      padded.first.validSampleCount != 1000) {
    throw StateError('Partial frame verification failed.');
  }

  final unpadded = stft
      .analyze(
        shortSignal,
        sampleRate: sampleRate,
        config: config,
        padEnd: false,
      )
      .toList();

  if (unpadded.isNotEmpty) {
    throw StateError('Unpadded frame verification failed.');
  }

  final silentFrame = padded.first;

  for (var bin = 0; bin < silentFrame.frequencyBinCount; bin++) {
    if (silentFrame.amplitudeAt(bin) != 0 ||
        silentFrame.amplitudeDbfsAt(bin) != -120.0 ||
        silentFrame.powerSpectralDensityAt(bin) != 0) {
      throw StateError('Silence verification failed.');
    }
  }

  print('');
  print('Frame positioning: PASSED');
  print('Partial frame handling: PASSED');
  print('Unpadded frame handling: PASSED');
  print('Silence handling: PASSED');
  print('All STFT verifications PASSED.');
}
