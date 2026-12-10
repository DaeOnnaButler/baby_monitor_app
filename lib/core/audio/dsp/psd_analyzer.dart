import '../../../models/audio/power_spectral_density.dart';
import '../../../models/audio/stft_config.dart';

import 'psd_accumulator.dart';
import 'stft.dart';
import 'streaming_stft.dart';

class PsdAnalyzer {
  final ShortTimeFourierTransform _stft;
  final StreamingStft _streamingStft;

  const PsdAnalyzer({
    ShortTimeFourierTransform stft = const ShortTimeFourierTransform(),
    StreamingStft streamingStft = const StreamingStft(),
  })  : _stft = stft,
        _streamingStft = streamingStft;

  PowerSpectralDensity analyzeSamples(
    List<double> samples, {
    required int sampleRate,
    StftConfig? config,
    bool includePartialFrames = false,
  }) {
    final settings = config ?? StftConfig();

    final accumulator = PsdAccumulator(
      includePartialFrames: includePartialFrames,
    );

    final frames = _stft.analyze(
      samples,
      sampleRate: sampleRate,
      config: settings,
      padEnd: includePartialFrames,
    );

    for (final frame in frames) {
      accumulator.addFrame(frame);
    }

    return accumulator.build();
  }

  Future<PowerSpectralDensity> analyzeStream(
    Stream<List<double>> sampleBlocks, {
    required int sampleRate,
    StftConfig? config,
    bool includePartialFrames = false,
  }) async {
    final settings = config ?? StftConfig();

    final accumulator = PsdAccumulator(
      includePartialFrames: includePartialFrames,
    );

    final frames = _streamingStft.analyze(
      sampleBlocks,
      sampleRate: sampleRate,
      config: settings,
      padEnd: includePartialFrames,
    );

    await for (final frame in frames) {
      accumulator.addFrame(frame);
    }

    return accumulator.build();
  }
}
