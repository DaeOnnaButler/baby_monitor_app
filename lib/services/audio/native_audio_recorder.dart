import 'package:record/record.dart';

import 'audio_recorder_interface.dart';

class NativeAudioRecorder implements AudioRecorderInterface {
  NativeAudioRecorder({
    AudioRecorder? recorder,
  }) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() {
    return _recorder.hasPermission();
  }

  @override
  Future<bool> isEncoderSupported(
    AudioEncoder encoder,
  ) {
    return _recorder.isEncoderSupported(encoder);
  }

  @override
  Future<void> start(
    RecordConfig config, {
    required String path,
  }) {
    return _recorder.start(
      config,
      path: path,
    );
  }

  @override
  Future<String?> stop() {
    return _recorder.stop();
  }

  @override
  Future<bool> isRecording() {
    return _recorder.isRecording();
  }

  @override
  Future<bool> isPaused() {
    return _recorder.isPaused();
  }

  @override
  Future<Amplitude> getAmplitude() {
    return _recorder.getAmplitude();
  }

  @override
  Stream<RecordState> onStateChanged() {
    return _recorder.onStateChanged();
  }

  @override
  Future<void> dispose() {
    return _recorder.dispose();
  }
}
