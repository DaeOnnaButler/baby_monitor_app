// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:isolate';

import 'package:fetal_monitoring_app_new/services/audio/waveform_worker.dart';
import '../test/fixtures/audio/wav_fixture_builder.dart';

Future<void> main() async {
  final directory = await Directory.systemTemp.createTemp(
    'soundscope_worker_',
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

    final request = <String, Object>{
      'filePath': file.path,
      'channelIndex': 0,
    };

    final waveform = await Isolate.run(
      () => generateWaveformInBackground(request),
    );

    print('===== BACKGROUND WORKER VERIFICATION =====');
    print('Waveform points: ${waveform.pointCount}');
    print('Total frames: ${waveform.totalFrames}');
    print('Duration: ${waveform.durationSeconds}');
    print('Peak amplitude: ${waveform.peakAmplitude}');

    if (waveform.pointCount != 300 ||
        waveform.totalFrames != 44100 ||
        waveform.durationSeconds != 1 ||
        (waveform.peakAmplitude - 0.5).abs() > 0.001) {
      throw StateError(
        'Background worker verification failed.',
      );
    }

    print('Background worker verification PASSED.');
  } finally {
    await directory.delete(recursive: true);
  }
}
