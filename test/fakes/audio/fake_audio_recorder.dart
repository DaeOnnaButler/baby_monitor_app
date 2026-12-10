import 'dart:async';
import 'dart:io';

import 'package:record/record.dart';

import 'package:fetal_monitoring_app_new/services/audio/audio_recorder_interface.dart';

class FakeAudioRecorder implements AudioRecorderInterface {
  double currentAmplitudeDb = -40.0;

  int amplitudeRequestCount = 0;

  bool amplitudeShouldFail = false;

  @override
  Future<Amplitude> getAmplitude() async {
    amplitudeRequestCount++;

    if (amplitudeShouldFail) {
      throw StateError('Simulated amplitude failure');
    }

    return Amplitude(
      current: currentAmplitudeDb,
      max: currentAmplitudeDb,
    );
  }

  final StreamController<RecordState> _states =
      StreamController<RecordState>.broadcast();

  bool permissionGranted = true;
  bool encoderSupported = true;

  bool recording = false;
  bool paused = false;
  bool disposed = false;

  bool failOnStart = false;
  bool failOnStop = false;
  bool failOnStateCheck = false;

  bool createFileOnStart = true;
  bool returnNullOnStop = false;

  List<int> recordingBytes = [1, 2, 3, 4];

  int permissionCalls = 0;
  int encoderChecks = 0;
  int startCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  String? lastPath;
  RecordConfig? lastConfig;
  AudioEncoder? lastCheckedEncoder;

  Completer<void>? startupGate;
  Completer<void>? stopGate;

  @override
  Future<bool> hasPermission() async {
    permissionCalls++;
    return permissionGranted;
  }

  @override
  Future<bool> isEncoderSupported(
    AudioEncoder encoder,
  ) async {
    encoderChecks++;
    lastCheckedEncoder = encoder;
    return encoderSupported;
  }

  @override
  Future<void> start(
    RecordConfig config, {
    required String path,
  }) async {
    startCalls++;

    lastConfig = config;
    lastPath = path;

    if (createFileOnStart) {
      await File(path).writeAsBytes(
        recordingBytes,
        flush: true,
      );
    }

    recording = true;
    paused = false;

    final gate = startupGate;

    if (gate != null) {
      await gate.future;
    }

    if (failOnStart) {
      throw StateError('Simulated recorder startup failure');
    }

    if (recording && !paused) {
      _states.add(RecordState.record);
    }
  }

  @override
  Future<String?> stop() async {
    stopCalls++;

    final gate = stopGate;

    if (gate != null) {
      await gate.future;
    }

    if (failOnStop) {
      throw StateError('Simulated recorder stop failure');
    }

    recording = false;
    paused = false;

    _states.add(RecordState.stop);

    return returnNullOnStop ? null : lastPath;
  }

  @override
  Future<bool> isRecording() async {
    if (failOnStateCheck) {
      throw StateError('Simulated recorder state failure');
    }

    return recording;
  }

  @override
  Future<bool> isPaused() async {
    if (failOnStateCheck) {
      throw StateError('Simulated recorder state failure');
    }

    return paused;
  }

  @override
  Stream<RecordState> onStateChanged() {
    return _states.stream;
  }

  void simulatePause() {
    if (disposed) return;

    recording = true;
    paused = true;

    _states.add(RecordState.pause);
  }

  void simulateUnexpectedStop() {
    if (disposed) return;

    recording = false;
    paused = false;

    _states.add(RecordState.stop);
  }

  void simulateStateError() {
    if (disposed) return;

    _states.addError(
      StateError('Simulated recorder stream error'),
    );
  }

  void releaseStartup() {
    final gate = startupGate;

    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  void releaseStop() {
    final gate = stopGate;

    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;

    if (disposed) return;

    disposed = true;
    recording = false;
    paused = false;

    releaseStartup();
    releaseStop();

    await _states.close();
  }
}
