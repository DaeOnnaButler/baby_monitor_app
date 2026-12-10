import '../../../models/audio/frequency_analysis_config.dart';
import '../../../models/audio/frequency_analysis_result.dart';
import '../../../models/audio/stft_frame.dart';
import '../../../models/audio/temporal_spectral_frame.dart';

import 'frequency_band_analyzer.dart';
import 'psd_accumulator.dart';
import 'spectral_feature_extractor.dart';
import 'spectral_peak_detector.dart';
import 'streaming_stft.dart';

class StreamingFrequencyAnalyzer {
  final StreamingStft _stft;

  final FrequencyBandAnalyzer _bandAnalyzer;

  final SpectralFeatureExtractor _featureExtractor;

  final SpectralPeakDetector _peakDetector;

  const StreamingFrequencyAnalyzer({
    StreamingStft stft = const StreamingStft(),
    FrequencyBandAnalyzer bandAnalyzer = const FrequencyBandAnalyzer(),
    SpectralFeatureExtractor featureExtractor =
        const SpectralFeatureExtractor(),
    SpectralPeakDetector peakDetector = const SpectralPeakDetector(),
  })  : _stft = stft,
        _bandAnalyzer = bandAnalyzer,
        _featureExtractor = featureExtractor,
        _peakDetector = peakDetector;

  Future<FrequencyAnalysisResult> analyze(
    Stream<List<double>> sampleBlocks, {
    required int sampleRate,
    FrequencyAnalysisConfig? config,
  }) async {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    final settings = config ?? FrequencyAnalysisConfig();

    final accumulator = PsdAccumulator(
      includePartialFrames: settings.includePartialFrames,
    );

    final temporalFrames = <TemporalSpectralFrame>[];

    var totalSamples = 0;

    var temporalStride = 1;

    // Count the samples as they pass through
    // the pipeline without storing the recording.
    final countedBlocks = sampleBlocks.map(
      (block) {
        totalSamples += block.length;
        return block;
      },
    );

    final frames = _stft.analyze(
      countedBlocks,
      sampleRate: sampleRate,
      config: settings.stftConfig,
      padEnd: true,
    );

    await for (final frame in frames) {
      accumulator.addFrame(frame);

      if (frame.isPartialFrame && !settings.includePartialFrames) {
        continue;
      }

      if (!settings.collectTemporalFeatures) {
        continue;
      }

      if (frame.frameIndex % temporalStride != 0) {
        continue;
      }

      // Increase the sampling stride when the
      // temporal result reaches its memory limit.
      //
      // This retains measurements across the
      // recording instead of keeping only its
      // earliest frames.
      while (temporalFrames.length >= settings.maximumTemporalFrames) {
        temporalStride *= 2;

        temporalFrames.removeWhere(
          (retained) => retained.frameIndex % temporalStride != 0,
        );

        if (frame.frameIndex % temporalStride != 0) {
          break;
        }
      }

      if (frame.frameIndex % temporalStride != 0) {
        continue;
      }

      temporalFrames.add(
        _analyzeTemporalFrame(
          frame,
          settings,
        ),
      );
    }

    final spectrum = accumulator.build();

    final bands = _bandAnalyzer.analyze(
      spectrum,
      bands: settings.frequencyBands,
    );

    final features = _featureExtractor.extract(spectrum);

    return FrequencyAnalysisResult(
      config: settings,
      spectrum: spectrum,
      bandAnalysis: bands,
      features: features,
      totalSamples: totalSamples,
      skippedPartialFrames: accumulator.skippedPartialFrames,
      temporalSamplingStride: temporalStride,
      temporalFrames: temporalFrames,
    );
  }

  TemporalSpectralFrame _analyzeTemporalFrame(
    StftFrame frame,
    FrequencyAnalysisConfig settings,
  ) {
    final accumulator = PsdAccumulator(
      includePartialFrames: true,
    );

    accumulator.addFrame(frame);

    final spectrum = accumulator.build();

    final features = _featureExtractor.extract(spectrum);

    final peaks = _peakDetector.detect(
      frame,
      config: settings.peakConfig,
    );

    return TemporalSpectralFrame(
      frameIndex: frame.frameIndex,
      startSample: frame.startSample,
      validSampleCount: frame.validSampleCount,
      sampleRate: frame.sampleRate,
      isPartialFrame: frame.isPartialFrame,
      features: features,
      peaks: peaks,
    );
  }
}
