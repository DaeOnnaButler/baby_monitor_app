// ignore_for_file: avoid_print

import 'dart:typed_data';

import 'package:fetal_monitoring_app_new/models/audio/spectrogram_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/spectrogram_data.dart';

void check(bool condition, String message) {
  if (!condition) {
    throw StateError(message);
  }
}

void main() {
  final config = SpectrogramConfig(
    maximumFrequencyHz: 4000,
  );

  final values = Float32List.fromList([
    -100,
    -80,
    -60,
    -40,
    -90,
    -70,
    -50,
    -30,
    -80,
    -60,
    -40,
    -20,
  ]);

  final data = SpectrogramData(
    sampleRate: 8192,
    numChannels: 2,
    channelIndex: 0,
    totalSamples: 24576,
    originalStftFrameCount: 21,
    config: config,
    timeEdges: [0, 1, 2, 3],
    frequencyEdges: [
      0,
      1000,
      2000,
      3000,
      4000,
    ],
    values: values,
  );

  print('===== SPECTROGRAM DATA VERIFICATION =====');

  check(data.timeBinCount == 3, 'Time bins');
  check(data.frequencyBinCount == 4, 'Frequency bins');
  check(data.cellCount == 12, 'Cell count');
  check(data.durationSeconds == 3, 'Duration');
  check(data.nyquistFrequency == 4096, 'Nyquist');
  check(data.isTimeAggregated, 'Time aggregation');

  check(
    data.dbAt(
          timeBin: 1,
          frequencyBin: 2,
        ) ==
        -50,
    'Matrix indexing',
  );

  check(
    data.normalizedAt(
          timeBin: 1,
          frequencyBin: 2,
        ) ==
        0.5,
    'Amplitude normalization',
  );

  check(
    data.timeCenterAt(1) == 1.5,
    'Time center',
  );

  check(
    data.frequencyCenterAt(2) == 2500,
    'Frequency center',
  );

  check(
    data.estimatedMatrixBytes == 48,
    'Matrix memory calculation',
  );

  // Verify defensive copying.
  values[0] = 0;

  check(
    data.dbAt(
          timeBin: 0,
          frequencyBin: 0,
        ) ==
        -100,
    'Input immutability',
  );

  final copiedValues = data.values;
  copiedValues[0] = 0;

  check(
    data.dbAt(
          timeBin: 0,
          frequencyBin: 0,
        ) ==
        -100,
    'Output immutability',
  );

  var rejectedInvalidIndex = false;

  try {
    data.dbAt(
      timeBin: 3,
      frequencyBin: 0,
    );
  } on RangeError {
    rejectedInvalidIndex = true;
  }

  check(
    rejectedInvalidIndex,
    'Invalid index rejection',
  );

  print('Time bins: ${data.timeBinCount}');
  print('Frequency bins: ${data.frequencyBinCount}');
  print('Total cells: ${data.cellCount}');
  print('Duration: ${data.durationSeconds} seconds');
  print('Nyquist: ${data.nyquistFrequency} Hz');
  print('Matrix bytes: ${data.estimatedMatrixBytes}');
  print('Matrix indexing: PASSED');
  print('Amplitude normalization: PASSED');
  print('Time and frequency boundaries: PASSED');
  print('Memory calculation: PASSED');
  print('Immutability: PASSED');
  print('Invalid index rejection: PASSED');
  print('All spectrogram data verifications PASSED.');
}
