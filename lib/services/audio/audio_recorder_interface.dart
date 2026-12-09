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

  Stream<RecordState> onStateChanged();

  Future<void> dispose();
}
