// ignore_for_file: avoid_print

import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/core/audio/dsp/fft.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/window_function.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_window_type.dart';

void checkClose(
  double actual,
  double expected,
  String label, {
  double tolerance = 1e-9,
}) {
  if (!actual.isFinite || (actual - expected).abs() > tolerance) {
    throw StateError(
      '$label: expected $expected, received $actual',
    );
  }
}

void main() {
  const window = WindowFunction();
  const fft = FastFourierTransform();

  const size = 4096;
  const sampleRate = 4096;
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

  const expectedGains = {
    AudioWindowType.rectangular: 1.0,
    AudioWindowType.hann: 0.5,
    AudioWindowType.hamming: 0.54,
    AudioWindowType.blackman: 0.42,
  };

  const expectedPowerGains = {
    AudioWindowType.rectangular: 1.0,
    AudioWindowType.hann: 0.375,
    AudioWindowType.hamming: 0.3974,
    AudioWindowType.blackman: 0.3046,
  };

  print('===== WINDOW FUNCTION VERIFICATION =====');

  for (final type in AudioWindowType.values) {
    final coefficients = window.generate(
      length: size,
      type: type,
    );

    final gain = window.coherentGain(coefficients);
    final powerGain = window.powerGain(coefficients);
    final enbw = window.equivalentNoiseBandwidth(coefficients);

    checkClose(
      gain,
      expectedGains[type]!,
      '${type.label} coherent gain',
    );

    checkClose(
      powerGain,
      expectedPowerGains[type]!,
      '${type.label} power gain',
    );

    final windowed = window.applyCoefficients(
      samples,
      coefficients,
    );

    final spectrum = fft.forward(windowed);

    final correctedAmplitude = 2 * spectrum.magnitudeAt(440) / (size * gain);

    checkClose(
      correctedAmplitude,
      amplitude,
      '${type.label} corrected amplitude',
    );

    final symmetric = window.generate(
      length: 1024,
      type: type,
      convention: AudioWindowConvention.symmetric,
    );

    for (var i = 0; i < symmetric.length; i++) {
      checkClose(
        symmetric[i],
        symmetric[symmetric.length - 1 - i],
        '${type.label} symmetry',
      );
    }

    print('');
    print('Window: ${type.label}');
    print('Coherent gain: ${gain.toStringAsFixed(6)}');
    print('Power gain: ${powerGain.toStringAsFixed(6)}');
    print('ENBW: ${enbw.toStringAsFixed(6)} bins');
    print(
      'Corrected amplitude: '
      '${correctedAmplitude.toStringAsFixed(9)}',
    );
    print('Symmetry verification: PASSED');
  }

  final hann = window.generate(
    length: 1025,
    type: AudioWindowType.hann,
    convention: AudioWindowConvention.symmetric,
  );

  checkClose(hann.first, 0.0, 'Hann start');
  checkClose(hann.last, 0.0, 'Hann end');
  checkClose(hann[512], 1.0, 'Hann center');

  print('');
  print('All window function verifications PASSED.');
}
