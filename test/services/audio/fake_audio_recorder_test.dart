import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

import '../../fakes/audio/fake_audio_recorder.dart';

void main() {
  late FakeAudioRecorder recorder;
  late Directory directory;
  late String path;

  const config = RecordConfig(
    encoder: AudioEncoder.wav,
    sampleRate: 44100,
    numChannels: 1,
  );

  setUp(() async {
    recorder = FakeAudioRecorder();

    directory = await Directory.systemTemp.createTemp(
      'soundscope_fake_recorder_',
    );

    path = '${directory.path}/recording.wav';
  });

  tearDown(() async {
    if (!recorder.disposed) {
      await recorder.dispose();
    }

    await directory.delete(recursive: true);
  });

  group('Recorder permissions and compatibility', () {
    test('Permission is granted by default', () async {
      expect(await recorder.hasPermission(), isTrue);
      expect(recorder.permissionCalls, 1);
    });

    test('Permission denial can be simulated', () async {
      recorder.permissionGranted = false;

      expect(await recorder.hasPermission(), isFalse);
    });

    test('Encoder support can be disabled', () async {
      recorder.encoderSupported = false;

      expect(
        await recorder.isEncoderSupported(AudioEncoder.wav),
        isFalse,
      );

      expect(recorder.encoderChecks, 1);
      expect(recorder.lastCheckedEncoder, AudioEncoder.wav);
    });
  });

  group('Recording operations', () {
    test('Starts a recording', () async {
      await recorder.start(config, path: path);

      expect(await recorder.isRecording(), isTrue);
      expect(recorder.startCalls, 1);
    });

    test('Preserves requested configuration', () async {
      await recorder.start(config, path: path);

      expect(recorder.lastConfig, config);
      expect(recorder.lastPath, path);
    });

    test('Creates a synthetic recording file', () async {
      await recorder.start(config, path: path);

      expect(await File(path).exists(), isTrue);

      expect(
        await File(path).readAsBytes(),
        recorder.recordingBytes,
      );
    });

    test('Stops recording and returns its path', () async {
      await recorder.start(config, path: path);

      expect(await recorder.stop(), path);
      expect(await recorder.isRecording(), isFalse);
      expect(recorder.stopCalls, 1);
    });

    test('Can return a null path when stopping', () async {
      recorder.returnNullOnStop = true;

      await recorder.start(config, path: path);

      expect(await recorder.stop(), isNull);
      expect(await File(path).exists(), isTrue);
    });

    test('Can simulate a missing recording file', () async {
      recorder.createFileOnStart = false;

      await recorder.start(config, path: path);

      expect(await File(path).exists(), isFalse);
    });

    test('Can simulate an empty recording file', () async {
      recorder.recordingBytes = [];

      await recorder.start(config, path: path);

      expect(await File(path).length(), 0);
    });
  });

  group('Recorder failures and interruptions', () {
    test('Startup failure preserves partial audio', () async {
      recorder.failOnStart = true;

      await expectLater(
        recorder.start(config, path: path),
        throwsStateError,
      );

      expect(await File(path).exists(), isTrue);
      expect(await recorder.isRecording(), isTrue);
    });

    test('Stop failure retains active recorder state', () async {
      await recorder.start(config, path: path);

      recorder.failOnStop = true;

      await expectLater(
        recorder.stop(),
        throwsStateError,
      );

      expect(await recorder.isRecording(), isTrue);
    });

    test('Recorder state checks can fail', () async {
      recorder.failOnStateCheck = true;

      await expectLater(
        recorder.isRecording(),
        throwsStateError,
      );

      await expectLater(
        recorder.isPaused(),
        throwsStateError,
      );
    });

    test('Pause event is emitted', () async {
      await recorder.start(config, path: path);

      final event = recorder.onStateChanged().first;

      recorder.simulatePause();

      expect(await event, RecordState.pause);
      expect(await recorder.isPaused(), isTrue);
      expect(await recorder.isRecording(), isTrue);
    });

    test('Unexpected stop event is emitted', () async {
      await recorder.start(config, path: path);

      final event = recorder.onStateChanged().first;

      recorder.simulateUnexpectedStop();

      expect(await event, RecordState.stop);
      expect(await recorder.isRecording(), isFalse);
    });
  });

  group('Delayed recorder operations', () {
    test('Startup can be delayed and released', () async {
      recorder.startupGate = Completer<void>();

      final operation = recorder.start(config, path: path);

      expect(recorder.startCalls, 1);
      expect(recorder.startupGate!.isCompleted, isFalse);

      recorder.releaseStartup();

      await operation;

      expect(await recorder.isRecording(), isTrue);
    });

    test('Stopping can be delayed and released', () async {
      await recorder.start(config, path: path);

      recorder.stopGate = Completer<void>();

      final operation = recorder.stop();

      expect(recorder.stopCalls, 1);
      expect(await recorder.isRecording(), isTrue);

      recorder.releaseStop();

      expect(await operation, path);
      expect(await recorder.isRecording(), isFalse);
    });

    test('Recorder resources can be disposed', () async {
      await recorder.start(config, path: path);

      await recorder.dispose();

      expect(recorder.disposed, isTrue);
      expect(recorder.recording, isFalse);
      expect(recorder.disposeCalls, 1);
    });
  });
}
