// ignore_for_file: avoid_print

import 'dart:io';

import 'package:fetal_monitoring_app_new/models/audio/spectrogram_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_config.dart';
import 'package:fetal_monitoring_app_new/services/audio/spectral_processing_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/spectrogram_generation_service.dart';

import 'verify_spectrogram_generation.dart' show createSyntheticWav;

Future<void> main() async {
  final directory = await Directory.systemTemp.createTemp('soundscope_worker_');

  try {
    final file = File(
      '${directory.path}/synthetic.wav',
    );

    await file.writeAsBytes(
      createSyntheticWav(),
    );

    const service = SpectralProcessingService();

    final config = SpectrogramConfig(
      stftConfig: StftConfig(
        fftSize: 2048,
        windowSize: 2048,
        hopSize: 512,
      ),
      maximumFrequencyHz: 2000,
    );

    print(
      '===== BACKGROUND PROCESSING VERIFICATION =====',
    );

    final stopwatch = Stopwatch()..start();

    final job = service.start(
      filePath: file.path,
      config: config,
    );

    final result = await job.result.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        job.cancel();
        throw StateError('Analysis timed out.');
      },
    );

    stopwatch.stop();

    if (!job.isFinished ||
        job.isCancelled ||
        result.originalStftFrameCount != 45 ||
        result.frequencyBinCount != 501) {
      throw StateError(
        'Background result verification failed.',
      );
    }

    print('Background generation: PASSED');
    print(
      'Processing time: '
      '${stopwatch.elapsedMilliseconds} ms',
    );

    // Compare the background result with direct
    // spectrogram generation.

    const directService = SpectrogramGenerationService();

    final direct = await directService.generateSpectrogram(
      file.path,
      config: config,
    );

    final backgroundValues = result.values;
    final directValues = direct.values;

    if (backgroundValues.length != directValues.length) {
      throw StateError('Matrix size mismatch.');
    }

    for (var i = 0; i < directValues.length; i++) {
      if (backgroundValues[i] != directValues[i]) {
        throw StateError(
          'Background matrix mismatch.',
        );
      }
    }

    print('Numerical consistency: PASSED');

    // Verify cancellation during worker startup.

    final cancelledJob = service.start(
      filePath: file.path,
      config: config,
    );

    final cancellationCheck = cancelledJob.result.then<bool>(
      (_) => false,
      onError: (Object error) => error is SpectralProcessingCancelledException,
    );

    cancelledJob.cancel();

    if (!await cancellationCheck ||
        !cancelledJob.isCancelled ||
        !cancelledJob.isFinished) {
      throw StateError(
        'Cancellation verification failed.',
      );
    }

    print('Startup cancellation: PASSED');

    // Verify worker error handling.

    final invalidJob = service.start(
      filePath: '${directory.path}/missing.wav',
      config: config,
    );

    var errorReceived = false;

    try {
      await invalidJob.result.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          invalidJob.cancel();
          throw StateError('Error check timed out.');
        },
      );
    } on SpectralProcessingException {
      errorReceived = true;
    }

    if (!errorReceived || !invalidJob.isFinished) {
      throw StateError(
        'Worker error verification failed.',
      );
    }

    print('Worker error handling: PASSED');

    // Verify that analysis can restart after
    // cancellation and failure.

    final restartedJob = service.start(
      filePath: file.path,
      config: config,
    );

    final restartedResult = await restartedJob.result.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        restartedJob.cancel();
        throw StateError('Restart timed out.');
      },
    );

    if (restartedResult.cellCount != result.cellCount) {
      throw StateError(
        'Restart verification failed.',
      );
    }

    print('Analysis restart: PASSED');
    print('');
    print(
      'All background processing '
      'verifications PASSED.',
    );
  } finally {
    await directory.delete(recursive: true);
  }
}
