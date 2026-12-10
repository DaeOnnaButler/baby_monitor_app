// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;

import 'package:fetal_monitoring_app_new/services/audio/waveform_generation_service.dart';
import '../test/fixtures/audio/wav_fixture_builder.dart';

Future<void> main() async {
  final directory = await Directory.systemTemp.createTemp(
    'soundscope_waveform_',
  );

  try {
    final file = File(
      '${directory.path}/synthetic.wav',
    );

    await file.writeAsBytes(
      WavFixtureBuilder.sineWave(
        sampleRate: 44100,
        frequency: 440,
        amplitude: 0.5,
      ),
    );

    const service = WaveformGenerationService();

    final waveform = await service.generateWaveform(
      file.path,
      targetPointCount: 300,
    );

    var totalFrames = 0;
    var sumSquares = 0.0;

    for (final point in waveform.points) {
      totalFrames += point.frameCount;

      sumSquares += point.rms * point.rms * point.frameCount;
    }

    final rms = math.sqrt(
      sumSquares / totalFrames,
    );

    print('===== WAVEFORM VERIFICATION =====');
    print('Waveform points: ${waveform.pointCount}');
    print('Original frames: ${waveform.totalFrames}');
    print('Covered frames: $totalFrames');
    print('Duration: ${waveform.durationSeconds}');
    print('Peak: ${waveform.peakAmplitude}');
    print('RMS: $rms');

    if (waveform.pointCount != 300 ||
        totalFrames != 44100 ||
        waveform.durationSeconds != 1 ||
        (waveform.peakAmplitude - 0.5).abs() > 0.001 ||
        (rms - 0.353553).abs() > 0.001) {
      throw StateError(
        'Waveform verification failed.',
      );
    }

    print('Waveform verification PASSED.');
  } finally {
    await directory.delete(recursive: true);
  }
}
