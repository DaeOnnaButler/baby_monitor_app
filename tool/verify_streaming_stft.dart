// ignore_for_file: avoid_print

import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/core/audio/dsp/stft.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/streaming_stft.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_config.dart';

Stream<List<double>> createBlocks(
  List<double> samples,
  int blockSize,
) async* {
  for (var start = 0; start < samples.length; start += blockSize) {
    yield samples.sublist(
      start,
      math.min(start + blockSize, samples.length),
    );
  }
}

Future<void> main() async {
  const regular = ShortTimeFourierTransform();
  const streaming = StreamingStft();

  final config = StftConfig(
    fftSize: 2048,
    windowSize: 2048,
    hopSize: 512,
  );

  const sampleRate = 8192;

  print('===== STREAMING STFT VERIFICATION =====');

  for (final length in [
    0,
    1000,
    2048,
    2049,
    8192,
    24599,
  ]) {
    final samples = List<double>.generate(
      length,
      (i) =>
          0.5 *
          math.sin(
            2 * math.pi * 440 * i / sampleRate,
          ),
    );

    for (final padEnd in [true, false]) {
      final expected = regular
          .analyze(
            samples,
            sampleRate: sampleRate,
            config: config,
            padEnd: padEnd,
          )
          .toList();

      for (final blockSize in [
        127,
        512,
        777,
        8192,
      ]) {
        final actual = await streaming
            .analyze(
              createBlocks(samples, blockSize),
              sampleRate: sampleRate,
              config: config,
              padEnd: padEnd,
            )
            .toList();

        if (actual.length != expected.length) {
          throw StateError(
            'Frame count mismatch.',
          );
        }

        for (var i = 0; i < actual.length; i++) {
          final a = actual[i];
          final e = expected[i];

          if (a.frameIndex != e.frameIndex ||
              a.startSample != e.startSample ||
              a.validSampleCount != e.validSampleCount) {
            throw StateError(
              'Frame positioning mismatch.',
            );
          }

          for (var bin = 0; bin < config.fftSize; bin++) {
            final realError =
                (a.spectrum.realAt(bin) - e.spectrum.realAt(bin)).abs();

            final imaginaryError =
                (a.spectrum.imaginaryAt(bin) - e.spectrum.imaginaryAt(bin))
                    .abs();

            if (realError > 1e-9 || imaginaryError > 1e-9) {
              throw StateError(
                'FFT coefficient mismatch.',
              );
            }
          }
        }
      }
    }

    print(
      '$length samples: PASSED '
      '(all block sizes and padding modes)',
    );
  }

  print('All streaming STFT verifications PASSED.');
}
