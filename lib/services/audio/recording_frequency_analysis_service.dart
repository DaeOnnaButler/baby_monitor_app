import 'dart:io';

import '../../core/audio/dsp/streaming_frequency_analyzer.dart';
import '../../models/audio/frequency_analysis_config.dart';
import '../../models/audio/recording_frequency_analysis.dart';

import 'audio_integrity_service.dart';
import 'pcm_decoder_service.dart';
import 'wav_inspection_service.dart';

class RecordingFrequencyAnalysisService {
  final WavInspectionService _inspectionService;

  final PcmDecoderService _decoderService;

  final AudioIntegrityService _integrityService;

  final StreamingFrequencyAnalyzer _analyzer;

  const RecordingFrequencyAnalysisService({
    WavInspectionService inspectionService = const WavInspectionService(),
    PcmDecoderService decoderService = const PcmDecoderService(),
    AudioIntegrityService integrityService = const AudioIntegrityService(),
    StreamingFrequencyAnalyzer analyzer = const StreamingFrequencyAnalyzer(),
  })  : _inspectionService = inspectionService,
        _decoderService = decoderService,
        _integrityService = integrityService,
        _analyzer = analyzer;

  /// Analyzes one channel of a compatible PCM WAV file.
  ///
  /// The source recording is opened for reading only.
  Future<RecordingFrequencyAnalysis> analyzeFile(
    String filePath, {
    FrequencyAnalysisConfig? config,
    int channelIndex = 0,
  }) async {
    if (filePath.trim().isEmpty) {
      throw ArgumentError(
        'Audio file path cannot be empty.',
      );
    }

    final startedAt = DateTime.now().toUtc();

    final file = File(filePath);

    if (!await file.exists()) {
      throw FileSystemException(
        'Audio file does not exist.',
        filePath,
      );
    }

    final settings = config ?? FrequencyAnalysisConfig();

    final initialChecksum =
        await _integrityService.calculateFileChecksum(filePath);

    final fileInfo = await _inspectionService.inspectFile(
      filePath,
    );

    if (!fileInfo.hasAudioData) {
      throw StateError(
        'The recording contains no audio samples.',
      );
    }

    if (channelIndex < 0 || channelIndex >= fileInfo.numChannels) {
      throw ArgumentError.value(
        channelIndex,
        'channelIndex',
        'Channel does not exist in this recording.',
      );
    }

    if (!settings.includePartialFrames &&
        fileInfo.sampleFrameCount < settings.stftConfig.windowSize) {
      throw ArgumentError(
        'Recording is shorter than the analysis '
        'window. Select a smaller window or '
        'explicitly enable partial frames.',
      );
    }

    var decodedFrames = 0;

    final sampleBlocks = _decoderService.decodeFile(filePath).map((block) {
      if (block.sampleRate != fileInfo.sampleRate ||
          block.numChannels != fileInfo.numChannels ||
          block.bitsPerSample != fileInfo.bitsPerSample) {
        throw StateError(
          'Audio properties changed during analysis.',
        );
      }

      if (block.startFrame != decodedFrames) {
        throw StateError(
          'Unexpected decoded sample sequence.',
        );
      }

      decodedFrames += block.frameCount;

      return block.channelSamples(channelIndex);
    });

    final analysis = await _analyzer.analyze(
      sampleBlocks,
      sampleRate: fileInfo.sampleRate,
      config: settings,
    );

    if (decodedFrames != fileInfo.sampleFrameCount ||
        analysis.totalSamples != fileInfo.sampleFrameCount) {
      throw StateError(
        'Incomplete audio analysis.',
      );
    }

    final finalChecksum =
        await _integrityService.calculateFileChecksum(filePath);

    if (initialChecksum.toLowerCase() != finalChecksum.toLowerCase()) {
      throw StateError(
        'Source audio changed during analysis.',
      );
    }

    final completedAt = DateTime.now().toUtc();

    return RecordingFrequencyAnalysis(
      fileInfo: fileInfo,
      channelIndex: channelIndex,
      sourceChecksum: initialChecksum,
      analysisStartedAt: startedAt,
      analysisCompletedAt: completedAt,
      analysis: analysis,
    );
  }
}
