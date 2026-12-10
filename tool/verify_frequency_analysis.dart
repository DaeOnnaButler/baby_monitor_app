import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fetal_monitoring_app_new/core/audio/dsp/streaming_frequency_analyzer.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/spectral_feature_extractor.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/frequency_band_analyzer.dart';
import 'package:fetal_monitoring_app_new/data/audio/frequency_band_presets.dart';
import 'package:fetal_monitoring_app_new/models/audio/frequency_analysis_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/frequency_band.dart';
import 'package:fetal_monitoring_app_new/models/audio/power_spectral_density.dart';
import 'package:fetal_monitoring_app_new/models/audio/stft_config.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_integrity_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/recording_frequency_analysis_service.dart';

int passed = 0;

void check(String description, bool condition) {
  if (!condition) {
    throw StateError('FAIL: $description');
  }

  passed++;
  stdout.writeln('PASS: $description');
}

bool approximatelyEqual(
  double actual,
  double expected, {
  double tolerance = 0.001,
}) {
  return (actual - expected).abs() <= tolerance;
}

Uint8List createSyntheticWav({
  required List<double> samples,
  required int sampleRate,
}) {
  final dataSize = samples.length * 2;

  final bytes = ByteData(44 + dataSize);

  void writeText(int offset, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(
        offset + i,
        text.codeUnitAt(i),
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

  for (var i = 0; i < samples.length; i++) {
    final value = (samples[i] * 32768).round().clamp(-32768, 32767).toInt();

    bytes.setInt16(
      44 + i * 2,
      value,
      Endian.little,
    );
  }

  return bytes.buffer.asUint8List();
}

Stream<List<double>> streamSamples(
  List<double> samples, {
  int blockSize = 777,
}) async* {
  for (var start = 0; start < samples.length; start += blockSize) {
    final end = math.min(
      start + blockSize,
      samples.length,
    );

    yield samples.sublist(start, end);
  }
}

Future<void> main() async {
  stdout.writeln('====================================');
  stdout.writeln('SoundScope Frequency Analysis');
  stdout.writeln('Consolidated Numerical Verification');
  stdout.writeln('====================================');

  const sampleRate = 8192;
  const durationSeconds = 3;
  const totalSamples = sampleRate * durationSeconds;

  final samples = List<double>.generate(
    totalSamples,
    (index) {
      final time = index / sampleRate;

      return 0.5 * math.sin(2 * math.pi * 440 * time) +
          0.25 * math.sin(2 * math.pi * 880 * time) +
          0.125 * math.sin(2 * math.pi * 1320 * time);
    },
  );

  final expectedPower = (0.5 * 0.5 + 0.25 * 0.25 + 0.125 * 0.125) / 2;

  final config = FrequencyAnalysisConfig(
    stftConfig: StftConfig(
      fftSize: 2048,
      windowSize: 2048,
      hopSize: 512,
    ),
    maximumTemporalFrames: 1000,
  );

  final directory =
      await Directory.systemTemp.createTemp('soundscope_frequency_');

  try {
    final file = File(
      '${directory.path}/synthetic_signal.wav',
    );

    await file.writeAsBytes(
      createSyntheticWav(
        samples: samples,
        sampleRate: sampleRate,
      ),
      flush: true,
    );

    const integrity = AudioIntegrityService();

    final originalChecksum = await integrity.calculateFileChecksum(
      file.path,
    );

    stdout.writeln('\n--- Recording-level analysis ---');

    final result = await const RecordingFrequencyAnalysisService().analyzeFile(
      file.path,
      config: config,
    );

    final analysis = result.analysis;
    final spectrum = analysis.spectrum;
    final features = analysis.features;

    check(
      'Correct sample rate',
      result.sampleRate == sampleRate,
    );

    check(
      'Correct channel count',
      result.numChannels == 1,
    );

    check(
      'Correct PCM bit depth',
      result.bitsPerSample == 16,
    );

    check(
      'Correct total sample count',
      analysis.totalSamples == totalSamples,
    );

    check(
      'Correct recording duration',
      approximatelyEqual(
        result.durationSeconds,
        3.0,
      ),
    );

    check(
      'Correct STFT frame count',
      analysis.analyzedFrameCount == 45,
    );

    check(
      'Correct FFT frequency resolution',
      approximatelyEqual(
        spectrum.frequencyResolution,
        4.0,
      ),
    );

    check(
      'Correct one-sided PSD length',
      spectrum.binCount == 1025,
    );

    stdout.writeln('\n--- Power spectral density ---');

    stdout.writeln('Expected power: $expectedPower');
    stdout.writeln('Measured power: ${spectrum.totalPower}');

    check(
      'PSD integrated power matches theoretical power',
      approximatelyEqual(
        spectrum.totalPower,
        expectedPower,
        tolerance: 0.0001,
      ),
    );

    check(
      'RMS matches theoretical RMS',
      approximatelyEqual(
        spectrum.estimatedRms,
        math.sqrt(expectedPower),
        tolerance: 0.0001,
      ),
    );

    check(
      'Dominant frequency is 440 Hz',
      approximatelyEqual(
        spectrum.dominantFrequencyHz!,
        440,
      ),
    );

    stdout.writeln('\n--- Spectral peak detection ---');

    final firstFrame = analysis.temporalFrames.first;
    final peaks = firstFrame.peaks;

    stdout.writeln(
      'Detected peaks: '
      '${peaks.map((peak) => peak.estimatedFrequencyHz.toStringAsFixed(2)).join(', ')} Hz',
    );

    for (final frequency in [440.0, 880.0, 1320.0]) {
      check(
        'Detected expected $frequency Hz peak',
        peaks.any(
          (peak) => approximatelyEqual(
            peak.estimatedFrequencyHz,
            frequency,
            tolerance: 2,
          ),
        ),
      );
    }

    check(
      'Strongest peak is 440 Hz',
      approximatelyEqual(
        peaks.first.estimatedFrequencyHz,
        440,
        tolerance: 2,
      ),
    );

    stdout.writeln('\n--- Frequency band power ---');

    final bands = analysis.bandAnalysis;

    final mid = bands.getBandById('mid')!;
    final upperMid = bands.getBandById('upper_mid')!;
    final high = bands.getBandById('high')!;

    check(
      '440 Hz band power is correct',
      approximatelyEqual(
        mid.power,
        0.125,
        tolerance: 0.0001,
      ),
    );

    check(
      '880 Hz band power is correct',
      approximatelyEqual(
        upperMid.power,
        0.03125,
        tolerance: 0.0001,
      ),
    );

    check(
      '1320 Hz band power is correct',
      approximatelyEqual(
        high.power,
        0.0078125,
        tolerance: 0.0001,
      ),
    );

    check(
      'Correct dominant frequency band',
      bands.dominantBand?.band.id == 'mid',
    );

    final fullSpectrum = const FrequencyBandAnalyzer().analyze(
      spectrum,
      bands: [
        FrequencyBandPresets.fullSpectrum(
          sampleRate,
        ),
      ],
    );

    check(
      'Full spectrum includes all spectral power',
      approximatelyEqual(
        fullSpectrum.coveragePercentage!,
        100,
      ),
    );

    final endpointSpectrum = PowerSpectralDensity(
      sampleRate: 8,
      fftSize: 8,
      frameCount: 1,
      values: [1, 0, 0, 0, 2],
    );

    final endpointBands = const FrequencyBandAnalyzer().analyze(
      endpointSpectrum,
      bands: [
        FrequencyBand(
          id: 'lower',
          label: 'Lower',
          minimumHz: 0,
          maximumHz: 2,
        ),
        FrequencyBand(
          id: 'upper',
          label: 'Upper',
          minimumHz: 2,
          maximumHz: 4,
        ),
      ],
    );

    check(
      'DC and Nyquist included without double counting',
      approximatelyEqual(
        endpointBands.coveredPower!,
        3,
      ),
    );

    stdout.writeln('\n--- Spectral features ---');

    final expectedCentroid =
        (440 * 0.125 + 880 * 0.03125 + 1320 * 0.0078125) / expectedPower;

    stdout.writeln('Expected centroid: $expectedCentroid Hz');
    stdout.writeln('Measured centroid: ${features.centroidHz} Hz');

    check(
      'Spectral centroid matches theoretical value',
      approximatelyEqual(
        features.centroidHz!,
        expectedCentroid,
        tolerance: 1,
      ),
    );

    check(
      'Spectral bandwidth is positive',
      features.bandwidthHz! > 0,
    );

    check(
      'Spectral flatness is within valid range',
      features.flatness! >= 0 && features.flatness! <= 1,
    );

    check(
      'Spectral entropy is within valid range',
      features.entropy! >= 0 && features.entropy! <= 1,
    );

    check(
      'Spectral rolloff ordering is correct',
      features.rolloff85Hz! <= features.rolloff95Hz!,
    );

    check(
      'Spectral crest factor is valid',
      features.crestFactor! >= 1,
    );

    stdout.writeln('\n--- Uniform spectrum verification ---');

    final uniformSpectrum = PowerSpectralDensity(
      sampleRate: sampleRate,
      fftSize: 2048,
      frameCount: 1,
      values: List<double>.filled(1025, 1),
    );

    final uniformFeatures = const SpectralFeatureExtractor().extract(
      uniformSpectrum,
    );

    check(
      'Uniform spectrum flatness equals one',
      approximatelyEqual(
        uniformFeatures.flatness!,
        1,
      ),
    );

    check(
      'Uniform spectrum entropy equals one',
      approximatelyEqual(
        uniformFeatures.entropy!,
        1,
      ),
    );

    check(
      'Uniform spectrum crest factor equals one',
      approximatelyEqual(
        uniformFeatures.crestFactor!,
        1,
      ),
    );

    check(
      'Uniform spectrum centroid is Nyquist divided by two',
      approximatelyEqual(
        uniformFeatures.centroidHz!,
        2048,
      ),
    );

    stdout.writeln('\n--- Streaming and temporal analysis ---');

    final reducedConfig = FrequencyAnalysisConfig(
      stftConfig: config.stftConfig,
      maximumTemporalFrames: 5,
    );

    const streamingAnalyzer = StreamingFrequencyAnalyzer();

    final complete = await streamingAnalyzer.analyze(
      streamSamples(samples),
      sampleRate: sampleRate,
      config: config,
    );

    final reduced = await streamingAnalyzer.analyze(
      streamSamples(samples, blockSize: 512),
      sampleRate: sampleRate,
      config: reducedConfig,
    );

    check(
      'Temporal retention limit respected',
      reduced.retainedTemporalFrameCount <= 5,
    );

    check(
      'Temporal downsampling detected',
      reduced.isTemporalDownsampled,
    );

    check(
      'All eligible frames included in PSD',
      reduced.analyzedFrameCount == complete.analyzedFrameCount,
    );

    check(
      'Temporal downsampling does not change PSD',
      approximatelyEqual(
        reduced.spectrum.totalPower,
        complete.spectrum.totalPower,
        tolerance: 1e-12,
      ),
    );

    check(
      'Temporal frames follow sampling stride',
      reduced.temporalFrames.every(
        (frame) => frame.frameIndex % reduced.temporalSamplingStride == 0,
      ),
    );

    stdout.writeln('\n--- Silence handling ---');

    final silence = await streamingAnalyzer.analyze(
      streamSamples(
        List<double>.filled(4096, 0),
      ),
      sampleRate: sampleRate,
      config: config,
    );

    check(
      'Silent signal detected correctly',
      silence.isSilent,
    );

    check(
      'Silent signal has zero spectral power',
      silence.spectrum.totalPower == 0,
    );

    check(
      'Silent signal has undefined centroid',
      silence.features.centroidHz == null,
    );

    check(
      'Silent signal has undefined dominant frequency',
      silence.dominantFrequencyHz == null,
    );

    check(
      'Silent signal has no spectral peaks',
      silence.temporalFrames.every(
        (frame) => frame.peaks.isEmpty,
      ),
    );

    stdout.writeln('\n--- Integrity and serialization ---');

    final finalChecksum = await integrity.calculateFileChecksum(
      file.path,
    );

    check(
      'Original recording remains unchanged',
      originalChecksum == finalChecksum,
    );

    check(
      'Analysis checksum matches original recording',
      result.sourceChecksum == originalChecksum,
    );

    final encoded = jsonEncode(result.toJson());
    final decoded = jsonDecode(encoded);

    check(
      'Complete analysis supports JSON serialization',
      decoded is Map && decoded['schemaVersion'] == 1,
    );

    check(
      'Silent analysis supports JSON serialization',
      jsonEncode(silence.toJson()).isNotEmpty,
    );

    stdout.writeln('\n====================================');
    stdout.writeln('ALL $passed VERIFICATION CHECKS PASSED');
    stdout.writeln('====================================');
  } finally {
    await directory.delete(recursive: true);
  }
}
