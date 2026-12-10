import 'package:record/record.dart';

abstract interface class AudioRecorderInterface {
  Future<bool> hasPermission();

  Future<bool> isEncoderSupported(
    AudioEncoder encoder,
  );

  Future<void> start(
    RecordConfig config, {
    required String path,
  });

  Future<String?> stop();

  Future<bool> isRecording();

  Future<bool> isPaused();

  /// Returns the current microphone amplitude in dBFS.
  Future<Amplitude> getAmplitude();

  Stream<RecordState> onStateChanged();

  Future<void> dispose();
}
