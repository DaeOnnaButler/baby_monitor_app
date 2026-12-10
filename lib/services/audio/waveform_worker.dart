import '../../models/audio/waveform_data.dart';
import 'waveform_generation_service.dart';

/// Generates a waveform without capturing Flutter widget state.
///
/// Only the file path and channel index are transferred
/// to the background isolate.
Future<WaveformData> generateWaveformInBackground(
  Map<String, Object> request,
) async {
  final filePath = request['filePath'] as String;
  final channelIndex = request['channelIndex'] as int;

  return const WaveformGenerationService().generateWaveform(
    filePath,
    channelIndex: channelIndex,
  );
}
