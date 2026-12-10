// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fetal_monitoring_app_new/models/audio/spectrogram_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_config.dart';
import 'package:fetal_monitoring_app_new/services/audio/spectrogram_generation_service.dart';

Uint8List createSyntheticWav() {
  const sampleRate = 8192;
  const frequencies = [440.0, 880.0, 1320.0];
  const sampleCount = sampleRate * 3;
  const dataSize = sampleCount * 2;

  final bytes = ByteData(44 + dataSize);

  void writeText(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes.setUint8(
        offset + i,
        value.codeUnitAt(i),
      );
    }
  }

  writeText(0, 'RIFF');
  bytes.setUint32(4, 36 + dataSize, Endian.little);
  writeText(8, 'WAVE');
  writeText(12, 'fmt ');

  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);

  writeText(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);

  for (var i = 0; i < sampleCount; i++) {
    final frequency = frequencies[i ~/ sampleRate];

    final sample = (0.5 *
            math.sin(
              2 * math.pi * frequency * i / sampleRate,
            ) *
            32767)
        .round();

    bytes.setInt16(
      44 + i * 2,
      sample,
      Endian.little,
    );
  }

  return bytes.buffer.asUint8List();
}

Future<void> main() async {
  final directory =
      await Directory.systemTemp.createTemp('soundscope_spectrogram_');

  try {
    final file = File(
      '${directory.path}/synthetic.wav',
    );

    final originalBytes = createSyntheticWav();

    await file.writeAsBytes(originalBytes);

    const service = SpectrogramGenerationService();

    final config = SpectrogramConfig(
      stftConfig: StftConfig(
        fftSize: 2048,
        windowSize: 2048,
        hopSize: 512,
      ),
      maximumFrequencyHz: 2000,
      maximumTimeBins: 100,
      maximumFrequencyBins: 1024,
    );

    final data = await service.generateSpectrogram(
      file.path,
      config: config,
    );

    print('===== SPECTROGRAM VERIFICATION =====');
    print('Sample rate: ${data.sampleRate} Hz');
    print('Duration: ${data.durationSeconds} seconds');
    print('Original frames: ${data.originalStftFrameCount}');
    print('Time bins: ${data.timeBinCount}');
    print('Frequency bins: ${data.frequencyBinCount}');
    print('Matrix bytes: ${data.estimatedMatrixBytes}');

    if (data.originalStftFrameCount != 45 ||
        data.timeBinCount != 45 ||
        data.frequencyBinCount != 501 ||
        data.durationSeconds != 3.0) {
      throw StateError(
        'Unexpected spectrogram dimensions.',
      );
    }

    const frequencies = [440.0, 880.0, 1320.0];

    for (var segment = 0; segment < frequencies.length; segment++) {
      final targetTime = segment + 0.5;

      var selectedTimeBin = -1;

      for (var t = 0; t < data.timeBinCount; t++) {
        if (data.timeStartAt(t) <= targetTime &&
            data.timeEndAt(t) > targetTime) {
          selectedTimeBin = t;
          break;
        }
      }

      if (selectedTimeBin < 0) {
        throw StateError('Time bin not found.');
      }

      var bestBin = 0;
      var bestDb = -double.infinity;

      for (var f = 0; f < data.frequencyBinCount; f++) {
        final db = data.dbAt(
          timeBin: selectedTimeBin,
          frequencyBin: f,
        );

        if (db > bestDb) {
          bestDb = db;
          bestBin = f;
        }
      }

      final detectedFrequency = data.frequencyCenterAt(bestBin);

      print('');
      print('Segment ${segment + 1}');
      print('Expected: ${frequencies[segment]} Hz');
      print('Detected: $detectedFrequency Hz');
      print('Peak amplitude: $bestDb dBFS');

      if ((detectedFrequency - frequencies[segment]).abs() > 4 ||
          (bestDb + 6.0206).abs() > 0.01) {
        throw StateError(
          'Spectral verification failed.',
        );
      }
    }

    final aggregated = await service.generateSpectrogram(
      file.path,
      config: SpectrogramConfig(
        stftConfig: config.stftConfig,
        maximumFrequencyHz: 2000,
        maximumTimeBins: 12,
        maximumFrequencyBins: 64,
      ),
    );

    if (aggregated.timeBinCount != 12 ||
        aggregated.frequencyBinCount != 64 ||
        aggregated.cellCount != 768 ||
        !aggregated.isTimeAggregated) {
      throw StateError(
        'Aggregation verification failed.',
      );
    }

    final finalBytes = await file.readAsBytes();

    if (finalBytes.length != originalBytes.length) {
      throw StateError('Original file size changed.');
    }

    for (var i = 0; i < originalBytes.length; i++) {
      if (originalBytes[i] != finalBytes[i]) {
        throw StateError(
          'Original audio was modified.',
        );
      }
    }

    print('');
    print('Time aggregation: PASSED');
    print('Frequency aggregation: PASSED');
    print('Original audio preservation: PASSED');
    print('All spectrogram generation verifications PASSED.');
  } finally {
    await directory.delete(recursive: true);
  }
}
