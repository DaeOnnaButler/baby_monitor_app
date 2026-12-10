import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fetal_monitoring_app_new/core/audio/dsp/biquad_filter_designer.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/cascaded_biquad_filter.dart';
import 'package:fetal_monitoring_app_new/core/audio/dsp/signal_comparison_accumulator.dart';

import 'package:fetal_monitoring_app_new/models/audio/digital_filter_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/filter_pipeline_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/filtered_audio_chunk.dart';
import 'package:fetal_monitoring_app_new/models/audio/frequency_analysis_config.dart';
import 'package:fetal_monitoring_app_new/models/audio/wav_output_config.dart';

import 'package:fetal_monitoring_app_new/services/audio/audio_file_processing_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_integrity_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/audio_processing_comparison_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/pcm_wav_writer.dart';
import 'package:fetal_monitoring_app_new/services/audio/pcm_decoder_service.dart';
import 'package:fetal_monitoring_app_new/services/audio/wav_inspection_service.dart';

int passed = 0;
int failed = 0;

void check(String name, bool condition) {
  if (condition) {
    passed++;
    stdout.writeln('PASS: $name');
  } else {
    failed++;
    stdout.writeln('FAIL: $name');
  }
}

void near(
  String name,
  double actual,
  double expected, {
  double tolerance = 1e-6,
}) {
  check(
    '$name (actual=$actual, expected=$expected)',
    actual.isFinite && (actual - expected).abs() <= tolerance,
  );
}

void section(String name) {
  stdout.writeln('\n================================');
  stdout.writeln(name);
  stdout.writeln('================================');
}

Future<void> expectFailure(
  String name,
  Future<void> Function() action,
) async {
  try {
    await action();
    check(name, false);
  } catch (_) {
    check(name, true);
  }
}

Future<void> writeWav({
  required String path,
  required int sampleRate,
  required int channels,
  required List<double> samples,
  int bitsPerSample = 16,
}) async {
  final writer = await PcmWavWriter.open(
    outputPath: path,
    sampleRate: sampleRate,
    numChannels: channels,
    config: WavOutputConfig(
      bitsPerSample: bitsPerSample,
    ),
  );

  try {
    await writer.writeChunk(
      FilteredAudioChunk(
        sampleRate: sampleRate,
        numChannels: channels,
        startFrame: 0,
        samples: samples,
      ),
    );

    await writer.finalize(
      expectedFrameCount: samples.length ~/ channels,
    );
  } finally {
    await writer.abort();
  }
}

Future<List<double>> decodeAll(String path) async {
  const decoder = PcmDecoderService();

  final samples = <double>[];

  await for (final chunk in decoder.decodeFile(path)) {
    samples.addAll(chunk.samples);
  }

  return samples;
}

Future<void> main() async {
  const sampleRate = 8192;
  const seconds = 4;
  const totalFrames = sampleRate * seconds;

  const designer = BiquadFilterDesigner();
  const integrity = AudioIntegrityService();
  const inspector = WavInspectionService();

  const processor = AudioFileProcessingService();

  const comparisonService = AudioProcessingComparisonService();

  final directory = await Directory.systemTemp.createTemp(
    'soundscope_filter_verification_',
  );

  try {
    section('1. FILTER FREQUENCY RESPONSES');

    final lowPass = designer.lowPass(
      cutoffHz: 300,
      sampleRate: sampleRate,
    );

    final highPass = designer.highPass(
      cutoffHz: 300,
      sampleRate: sampleRate,
    );

    final bandPass = designer.bandPass(
      lowerFrequencyHz: 300,
      upperFrequencyHz: 800,
      sampleRate: sampleRate,
    );

    final notch = designer.notch(
      centerFrequencyHz: 500,
      sampleRate: sampleRate,
    );

    check('Low-pass filter is stable', lowPass.isStable);
    check('High-pass filter is stable', highPass.isStable);
    check('Band-pass filter is stable', bandPass.isStable);
    check('Notch filter is stable', notch.isStable);

    near(
      'Low-pass DC gain',
      lowPass.magnitudeAt(
        frequencyHz: 0,
        sampleRate: sampleRate,
      ),
      1,
    );

    near(
      'Low-pass cutoff magnitude',
      lowPass.magnitudeAt(
        frequencyHz: 300,
        sampleRate: sampleRate,
      ),
      1 / math.sqrt(2),
    );

    check(
      'Low-pass attenuates 1500 Hz',
      lowPass.magnitudeAt(
            frequencyHz: 1500,
            sampleRate: sampleRate,
          ) <
          0.05,
    );

    near(
      'High-pass rejects DC',
      highPass.magnitudeAt(
        frequencyHz: 0,
        sampleRate: sampleRate,
      ),
      0,
    );

    near(
      'High-pass cutoff magnitude',
      highPass.magnitudeAt(
        frequencyHz: 300,
        sampleRate: sampleRate,
      ),
      1 / math.sqrt(2),
    );

    check(
      'High-pass preserves 1500 Hz',
      highPass.magnitudeAt(
            frequencyHz: 1500,
            sampleRate: sampleRate,
          ) >
          0.99,
    );

    near(
      'Band-pass lower cutoff',
      bandPass.magnitudeAt(
        frequencyHz: 300,
        sampleRate: sampleRate,
      ),
      1 / math.sqrt(2),
    );

    near(
      'Band-pass upper cutoff',
      bandPass.magnitudeAt(
        frequencyHz: 800,
        sampleRate: sampleRate,
      ),
      1 / math.sqrt(2),
    );

    final centerFrequency = designer.bandPassPeakFrequencyHz(
      lowerFrequencyHz: 300,
      upperFrequencyHz: 800,
      sampleRate: sampleRate,
    );

    near(
      'Band-pass peak magnitude',
      bandPass.magnitudeAt(
        frequencyHz: centerFrequency,
        sampleRate: sampleRate,
      ),
      1,
    );

    near(
      'Notch center rejection',
      notch.magnitudeAt(
        frequencyHz: 500,
        sampleRate: sampleRate,
      ),
      0,
    );

    section('2. CASCADED AND STREAMING FILTERS');

    final pipeline = FilterPipelineConfig(
      name: 'Verification pipeline',
      filters: [
        DigitalFilterConfig.highPass(
          cutoffHz: 40,
        ),
        DigitalFilterConfig.lowPass(
          cutoffHz: 300,
        ),
      ],
    );

    final cascade = CascadedBiquadFilter.fromConfig(
      config: pipeline,
      sampleRate: sampleRate,
    );

    check('Cascade is stable', cascade.isStable);

    check(
      'Cascade contains two sections',
      cascade.sectionCount == 2,
    );

    check(
      'Cascade has nominal order four',
      cascade.nominalFilterOrder == 4,
    );

    final input = Float64List.fromList(
      List.generate(
        totalFrames,
        (i) {
          final t = i / sampleRate;

          return 0.4 * math.sin(2 * math.pi * 100 * t) +
              0.2 * math.sin(2 * math.pi * 500 * t) +
              0.1 * math.sin(2 * math.pi * 1500 * t);
        },
      ),
    );

    final fullOutput = cascade.freshInstance().processBlock(input);

    final streamingCascade = cascade.freshInstance();

    final streamingOutput = <double>[];

    const blockSize = 137;

    for (var start = 0; start < input.length; start += blockSize) {
      final end = math.min(
        start + blockSize,
        input.length,
      );

      streamingOutput.addAll(
        streamingCascade.processBlock(
          input.sublist(start, end),
        ),
      );
    }

    check(
      'Streaming output length matches input',
      streamingOutput.length == input.length,
    );

    var maximumDifference = 0.0;

    for (var i = 0; i < fullOutput.length; i++) {
      maximumDifference = math.max(
        maximumDifference,
        (fullOutput[i] - streamingOutput[i]).abs(),
      );
    }

    near(
      'Chunk-independent filtering',
      maximumDifference,
      0,
      tolerance: 1e-12,
    );

    check(
      'Streaming sample count is correct',
      streamingCascade.processedSampleCount == input.length,
    );

    streamingCascade.reset();

    check(
      'Reset clears processed sample count',
      streamingCascade.processedSampleCount == 0,
    );

    section('3. SIGNAL COMPARISON METRICS');

    final accumulator = SignalComparisonAccumulator();

    accumulator.addBlock(
      original: [-0.8, -0.4, 0.4, 0.8],
      processed: [-0.4, -0.2, 0.2, 0.4],
    );

    final metrics = accumulator.build();

    near('Amplitude ratio', metrics.rmsGain!, 0.5);

    near(
      'RMS gain in dB',
      metrics.rmsGainDb!,
      -6.020599913,
    );

    near(
      'RMS reduction',
      metrics.rmsReductionPercentage!,
      50,
    );

    near(
      'Pearson correlation',
      metrics.pearsonCorrelation!,
      1,
    );

    near(
      'Cosine similarity',
      metrics.cosineSimilarity!,
      1,
    );

    near(
      'Relative residual power',
      metrics.relativeResidualPower!,
      0.25,
    );

    near(
      'Mean absolute error',
      metrics.meanAbsoluteError,
      0.3,
    );

    near(
      'Maximum absolute difference',
      metrics.maximumAbsoluteDifference,
      0.4,
    );

    accumulator.reset();

    accumulator.addBlock(
      original: [0, 0, 0],
      processed: [0, 0, 0],
    );

    final silence = accumulator.build();

    check('Silence is identical', silence.isIdentical);

    check(
      'Silent Pearson correlation is undefined',
      silence.pearsonCorrelation == null,
    );

    check(
      'Silent cosine similarity is undefined',
      silence.cosineSimilarity == null,
    );

    check(
      'Silent RMS gain is undefined',
      silence.rmsGain == null,
    );

    section('4. SYNTHETIC WAV GENERATION');

    final sourcePath = '${directory.path}/original.wav';

    await writeWav(
      path: sourcePath,
      sampleRate: sampleRate,
      channels: 1,
      samples: input,
    );

    final sourceInfo = await inspector.inspectFile(sourcePath);

    final originalChecksum = await integrity.calculateFileChecksum(sourcePath);

    check(
      'Source WAV sample rate',
      sourceInfo.sampleRate == sampleRate,
    );

    check(
      'Source WAV frame count',
      sourceInfo.sampleFrameCount == totalFrames,
    );

    check(
      'Source WAV bit depth',
      sourceInfo.bitsPerSample == 16,
    );

    near(
      'Source WAV duration',
      sourceInfo.durationSeconds,
      seconds.toDouble(),
    );

    section('5. INTEGRATED AUDIO PROCESSING');

    final outputPath = '${directory.path}/filtered.wav';

    final result = await processor.processFile(
      sourcePath: sourcePath,
      outputPath: outputPath,
      pipelineConfig: pipeline,
      expectedSourceChecksum: originalChecksum,
      outputConfig: WavOutputConfig(
        bitsPerSample: 24,
      ),
      framesPerChunk: 137,
    );

    check(
      'Processed WAV exists',
      await File(outputPath).exists(),
    );

    check(
      'Original checksum preserved',
      await integrity.calculateFileChecksum(sourcePath) == originalChecksum,
    );

    check(
      'Processed checksum verified',
      await integrity.calculateFileChecksum(outputPath) ==
          result.outputChecksum,
    );

    check(
      'Original and processed checksums differ',
      result.sourceChecksum != result.outputChecksum,
    );

    check(
      'Processed sample rate preserved',
      result.sampleRate == sampleRate,
    );

    check(
      'Processed frame count preserved',
      result.totalFrames == totalFrames,
    );

    check(
      'Processed channel count preserved',
      result.numChannels == 1,
    );

    check(
      'Processed bit depth is 24',
      result.outputBitsPerSample == 24,
    );

    check(
      'No samples clipped',
      result.clippedSampleCount == 0,
    );

    check(
      'Processing statistics sample count',
      result.statistics.sampleCount == totalFrames,
    );

    check(
      'Filter provenance contains two sections',
      result.provenance.filterCount == 2,
    );

    section('6. CONSOLIDATED COMPARISON');

    final comparison = await comparisonService.compare(
      processingResult: result,
      frequencyConfig: FrequencyAnalysisConfig(
        collectTemporalFeatures: false,
      ),
      framesPerChunk: 137,
    );

    check(
      'Complete spectral comparison',
      comparison.hasCompleteSpectralComparison,
    );

    check(
      'Correct signal comparison sample count',
      comparison.signalComparison.overallMetrics.sampleCount == totalFrames,
    );

    check(
      'Filtered recording has lower RMS',
      comparison.signalComparison.overallMetrics.processedRms <
          comparison.signalComparison.overallMetrics.originalRms,
    );

    check(
      'Processed signal differs from original',
      !comparison.hasIdenticalSamples,
    );

    final spectrum = comparison.spectralComparisonForChannel(0)!;

    final originalPsd = spectrum.original.analysis.spectrum;

    final processedPsd = spectrum.processed.analysis.spectrum;

    double gainAt(double frequency) {
      final bin = (frequency / originalPsd.frequencyResolution).round();

      return 10 *
          math.log(
            processedPsd.powerDensityAt(bin) / originalPsd.powerDensityAt(bin),
          ) /
          math.ln10;
    }

    final gain100 = gainAt(100);
    final gain500 = gainAt(500);
    final gain1500 = gainAt(1500);

    stdout.writeln('100 Hz gain: $gain100 dB');
    stdout.writeln('500 Hz gain: $gain500 dB');
    stdout.writeln('1500 Hz gain: $gain1500 dB');

    check(
      '100 Hz component largely preserved',
      gain100 > -1 && gain100 < 0.5,
    );

    check(
      '500 Hz component attenuated',
      gain500 < -8,
    );

    check(
      '1500 Hz component strongly attenuated',
      gain1500 < -25,
    );

    final encoded = jsonEncode(
      comparison.toJson(),
    );

    final decoded = jsonDecode(encoded) as Map<String, dynamic>;

    check(
      'Comparison JSON is serializable',
      decoded['schemaVersion'] == 1,
    );

    check(
      'Local source path excluded by default',
      !encoded.contains(sourcePath),
    );

    check(
      'Local output path excluded by default',
      !encoded.contains(outputPath),
    );

    section('7. IDENTITY PIPELINE');

    final identityPath = '${directory.path}/identity.wav';

    final identity = await processor.processFile(
      sourcePath: sourcePath,
      outputPath: identityPath,
      pipelineConfig: FilterPipelineConfig.identity(),
      outputConfig: WavOutputConfig(
        bitsPerSample: 16,
      ),
    );

    final identityComparison = await comparisonService.compare(
      processingResult: identity,
      includeSpectralComparison: false,
    );

    check(
      'Identity preserves decoded samples',
      identityComparison.hasIdenticalSamples,
    );

    near(
      'Identity residual RMS',
      identityComparison.signalComparison.overallMetrics.residualRms,
      0,
    );

    check(
      'Optional spectral analysis can be disabled',
      !identityComparison.hasSpectralComparisons,
    );

    section('8. STEREO CHANNEL INDEPENDENCE');

    final stereoPath = '${directory.path}/stereo.wav';

    final stereoSamples = <double>[
      for (var i = 0; i < sampleRate; i++) ...[
        0.5 *
            math.sin(
              2 * math.pi * 100 * i / sampleRate,
            ),
        0.0,
      ],
    ];

    await writeWav(
      path: stereoPath,
      sampleRate: sampleRate,
      channels: 2,
      samples: stereoSamples,
    );

    final stereoOutputPath = '${directory.path}/stereo_filtered.wav';

    final stereoResult = await processor.processFile(
      sourcePath: stereoPath,
      outputPath: stereoOutputPath,
      pipelineConfig: pipeline,
      framesPerChunk: 137,
    );

    final stereoOutput = await decodeAll(stereoOutputPath);

    var rightChannelPeak = 0.0;

    for (var i = 1; i < stereoOutput.length; i += 2) {
      rightChannelPeak = math.max(
        rightChannelPeak,
        stereoOutput[i].abs(),
      );
    }

    near(
      'Silent right channel remains silent',
      rightChannelPeak,
      0,
    );

    final stereoComparison = await comparisonService.compare(
      processingResult: stereoResult,
      includeSpectralComparison: false,
    );

    check(
      'Stereo comparison has two channels',
      stereoComparison.signalComparison.channelMetrics.length == 2,
    );

    check(
      'Right channel remains identical',
      stereoComparison.signalComparison.metricsForChannel(1).isIdentical,
    );

    section('9. PCM ENCODING BIT DEPTHS');

    for (final bits in [16, 24, 32]) {
      final path = '${directory.path}/pcm_$bits.wav';

      const samples = [
        -1.0,
        -0.5,
        0.0,
        0.5,
        0.75,
      ];

      await writeWav(
        path: path,
        sampleRate: sampleRate,
        channels: 1,
        samples: samples,
        bitsPerSample: bits,
      );

      final info = await inspector.inspectFile(path);

      final actual = await decodeAll(path);

      check(
        '$bits-bit WAV header',
        info.bitsPerSample == bits,
      );

      check(
        '$bits-bit WAV frame count',
        info.sampleFrameCount == samples.length,
      );

      var error = 0.0;

      for (var i = 0; i < samples.length; i++) {
        error = math.max(
          error,
          (samples[i] - actual[i]).abs(),
        );
      }

      near(
        '$bits-bit PCM round trip',
        error,
        0,
        tolerance: 1e-9,
      );
    }

    section('10. FAILURE HANDLING');

    await expectFailure(
      'Existing output cannot be overwritten',
      () async {
        await processor.processFile(
          sourcePath: sourcePath,
          outputPath: outputPath,
          pipelineConfig: pipeline,
        );
      },
    );

    await expectFailure(
      'Original cannot be overwritten',
      () async {
        await processor.processFile(
          sourcePath: sourcePath,
          outputPath: sourcePath,
          pipelineConfig: pipeline,
        );
      },
    );

    await expectFailure(
      'Incorrect source checksum rejected',
      () async {
        await processor.processFile(
          sourcePath: sourcePath,
          outputPath: '${directory.path}/bad_hash.wav',
          pipelineConfig: pipeline,
          expectedSourceChecksum: List.filled(64, '0').join(),
        );
      },
    );

    await expectFailure(
      'Frequency above Nyquist rejected',
      () async {
        await processor.processFile(
          sourcePath: sourcePath,
          outputPath: '${directory.path}/bad_filter.wav',
          pipelineConfig: FilterPipelineConfig(
            filters: [
              DigitalFilterConfig.lowPass(
                cutoffHz: 5000,
              ),
            ],
          ),
        );
      },
    );

    check(
      'Invalid processing creates no output',
      !await File(
        '${directory.path}/bad_filter.wav',
      ).exists(),
    );

    check(
      'Original still unchanged after all experiments',
      await integrity.calculateFileChecksum(sourcePath) == originalChecksum,
    );
  } catch (error, stackTrace) {
    failed++;

    stderr.writeln('UNEXPECTED ERROR: $error');
    stderr.writeln(stackTrace);
  } finally {
    await directory.delete(recursive: true);
  }

  section('FINAL VERIFICATION SUMMARY');

  stdout.writeln('Passed: $passed');
  stdout.writeln('Failed: $failed');
  stdout.writeln('Total: ${passed + failed}');

  if (failed == 0) {
    stdout.writeln(
      'ALL AUDIO FILTERING CHECKS PASSED',
    );
  } else {
    exitCode = 1;
  }
}
