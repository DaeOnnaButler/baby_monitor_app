// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/services/audio/pcm_decoder_service.dart';
import '../test/fixtures/audio/wav_fixture_builder.dart';

Future<void> main() async {
  final directory = await Directory.systemTemp.createTemp(
    'soundscope_pcm_verification_',
  );

  try {
    final file = File(
      '${directory.path}/synthetic_440hz.wav',
    );

    await file.writeAsBytes(
      WavFixtureBuilder.sineWave(
        sampleRate: 44100,
        frequency: 440,
        amplitude: 0.5,
        duration: const Duration(seconds: 1),
      ),
    );

    const decoder = PcmDecoderService();

    var totalFrames = 0;
    var totalSamples = 0;
    var chunkCount = 0;

    var minimum = double.infinity;
    var maximum = double.negativeInfinity;
    var sumSquares = 0.0;

    await for (final block in decoder.decodeFile(
      file.path,
    )) {
      chunkCount++;

      if (block.startFrame != totalFrames) {
        throw StateError('Unexpected frame offset.');
      }

      totalFrames += block.frameCount;

      for (final sample in block.samples) {
        totalSamples++;

        minimum = math.min(minimum, sample);
        maximum = math.max(maximum, sample);

        sumSquares += sample * sample;
      }
    }

    final rms = math.sqrt(
      sumSquares / totalSamples,
    );

    print('===== PCM DECODER VERIFICATION =====');
    print('Synthetic signal: 440 Hz sine wave');
    print('Sample rate: 44100 Hz');
    print('Bit depth: 16-bit PCM');
    print('Expected duration: 1 second');
    print('Decoded frames: $totalFrames');
    print('Decoded samples: $totalSamples');
    print('Decoded chunks: $chunkCount');
    print('Minimum: ${minimum.toStringAsFixed(6)}');
    print('Maximum: ${maximum.toStringAsFixed(6)}');
    print('RMS: ${rms.toStringAsFixed(6)}');

    if (totalFrames != 44100 ||
        totalSamples != 44100 ||
        chunkCount != 6 ||
        (minimum + 0.5).abs() > 0.001 ||
        (maximum - 0.5).abs() > 0.001 ||
        (rms - 0.353553).abs() > 0.001) {
      throw StateError(
        'PCM verification failed.',
      );
    }

    print('PCM verification PASSED.');
  } finally {
    await directory.delete(recursive: true);
  }
}
