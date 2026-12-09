import 'package:fetal_monitoring_app_new/widgets/save_recording_dialog.dart';
import 'package:fetal_monitoring_app_new/widgets/audio/audio_capture_mode_selector.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_capture_config.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

import 'package:fetal_monitoring_app_new/pages/patient/audio_monitor_page.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';

import '../../fakes/audio/fake_audio_recorder.dart';
import '../../fakes/audio/fake_audio_player.dart';

void main() {
  late FakeAudioRecorder recorder;
  late FakeAudioPlayer player;
  late Directory directory;
  late RecordingStorageService storage;
  late PregnancyStorageService pregnancyStorage;

  setUp(() async {
    recorder = FakeAudioRecorder();
    player = FakeAudioPlayer();

    directory = await Directory.systemTemp.createTemp(
      'soundscope_audio_monitor_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(directory);
    await pregnancyStorage.loadPregnancies();

    storage = RecordingStorageService.forTesting(
      appDirectory: directory,
      pregnancyStorage: pregnancyStorage,
    );
  });

  tearDown(() async {
    if (!recorder.disposed) {
      await recorder.dispose();
    }

    if (!player.disposed) {
      await player.dispose();
    }

    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  Future<void> openMonitor(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AudioMonitorPage(
          recorder: recorder,
          player: player,
          storageService: storage,
          pregnancyStorageService: pregnancyStorage,
          temporaryDirectoryProvider: () async => directory,
        ),
      ),
    );

    await tester.pump();
  }

  Future<void> tapRecord(WidgetTester tester) async {
    final button = find.text('Record audio');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  Future<void> closeMonitor(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  group('Audio Monitor initialization', () {
    testWidgets('Audio Monitor opens successfully', (tester) async {
      await openMonitor(tester);

      expect(find.text('Audio Memories'), findsOneWidget);
      expect(find.text('Ready to record'), findsOneWidget);
      expect(find.text('Record audio'), findsOneWidget);

      expect(tester.takeException(), isNull);

      await closeMonitor(tester);
    });

    testWidgets('Opening the page does not activate microphone',
        (tester) async {
      await openMonitor(tester);

      expect(recorder.permissionCalls, 0);
      expect(recorder.startCalls, 0);
      expect(recorder.recording, isFalse);

      await closeMonitor(tester);
    });

    testWidgets('Opening the page does not start playback', (tester) async {
      await openMonitor(tester);

      expect(player.playCalls, 0);
      expect(player.loadCalls, 0);
      expect(player.playing, isFalse);

      await closeMonitor(tester);
    });
  });

  group('Microphone permissions', () {
    testWidgets('Requests microphone permission when recording',
        (tester) async {
      recorder.permissionGranted = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(recorder.permissionCalls, 1);

      await closeMonitor(tester);
    });

    testWidgets('Denied permission prevents recording', (tester) async {
      recorder.permissionGranted = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(recorder.startCalls, 0);
      expect(recorder.encoderChecks, 0);
      expect(recorder.recording, isFalse);

      expect(
        find.textContaining('Microphone access is required'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Record button remains available after denial', (tester) async {
      recorder.permissionGranted = false;

      await openMonitor(tester);
      await tapRecord(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Record audio'),
      );

      expect(button.onPressed, isNotNull);

      await closeMonitor(tester);
    });
  });

  group('Encoder compatibility', () {
    testWidgets('Checks encoder support before starting', (tester) async {
      recorder.encoderSupported = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(recorder.permissionCalls, 1);
      expect(recorder.encoderChecks, 1);
      expect(recorder.startCalls, 0);

      await closeMonitor(tester);
    });

    testWidgets('Standard mode requests AAC encoding', (tester) async {
      recorder.encoderSupported = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(
        recorder.lastCheckedEncoder,
        AudioEncoder.aacLc,
      );

      await closeMonitor(tester);
    });

    testWidgets('Unsupported encoder displays a warning', (tester) async {
      recorder.encoderSupported = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(
        find.textContaining(
          'selected recording format is not supported',
        ),
        findsOneWidget,
      );

      expect(recorder.startCalls, 0);

      await closeMonitor(tester);
    });

    testWidgets('Unsupported encoder does not trigger fallback',
        (tester) async {
      recorder.encoderSupported = false;

      await openMonitor(tester);
      await tapRecord(tester);

      expect(recorder.encoderChecks, 1);
      expect(recorder.startCalls, 0);
      expect(recorder.lastConfig, isNull);

      await closeMonitor(tester);
    });
  });

  group('Recording startup', () {
    testWidgets('Successful startup activates recording controls',
        (tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.startCalls, 1);
      expect(recorder.recording, isTrue);
      expect(find.text('Stop recording'), findsOneWidget);
      expect(
        find.text('Recording in progress'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Standard recording requests correct settings', (tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      final config = recorder.lastConfig!;

      expect(config.encoder, AudioEncoder.aacLc);
      expect(config.sampleRate, 44100);
      expect(config.numChannels, 1);
      expect(config.autoGain, isFalse);
      expect(config.echoCancel, isFalse);
      expect(config.noiseSuppress, isFalse);

      expect(recorder.lastPath, endsWith('.m4a'));

      await closeMonitor(tester);
    });

    testWidgets('Delayed startup disables the record button', (tester) async {
      recorder.createFileOnStart = false;
      recorder.startupGate = Completer<void>();

      await openMonitor(tester);
      await tapRecord(tester);

      expect(
        find.text('Starting recording...'),
        findsOneWidget,
      );

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Starting recording...',
        ),
      );

      expect(button.onPressed, isNull);
      expect(recorder.startCalls, 1);

      recorder.releaseStartup();

      await tester.pump();
      await tester.pump();

      expect(find.text('Stop recording'), findsOneWidget);

      await closeMonitor(tester);
    });
  });

  group('Resource cleanup', () {
    testWidgets('Disposing page releases recorder and player', (tester) async {
      await openMonitor(tester);
      await closeMonitor(tester);

      expect(recorder.disposed, isTrue);
      expect(player.disposed, isTrue);

      expect(recorder.disposeCalls, 1);
      expect(player.disposeCalls, 1);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Disposing active page stops simulated capture',
        (tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.recording, isTrue);

      await closeMonitor(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.disposed, isTrue);
      expect(player.disposed, isTrue);

      expect(tester.takeException(), isNull);
    });
  });

  group('Recording finalization and recovery', () {
    Future<void> startWithFile(WidgetTester tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.recording, isTrue);
      expect(recorder.lastPath, isNotNull);

      await tester.runAsync(() async {
        await File(recorder.lastPath!).writeAsBytes(
          recorder.recordingBytes,
          flush: true,
        );
      });
    }

    Future<void> stopCapture(WidgetTester tester) async {
      final button = find.text('Stop recording');

      await tester.ensureVisible(button);

      await tester.runAsync(() async {
        await tester.tap(button);

        for (var i = 0; i < 100; i++) {
          if (!recorder.recording) {
            await Future<void>.delayed(
              const Duration(milliseconds: 30),
            );
            break;
          }

          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        }
      });

      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 350),
      );
    }

    testWidgets('Stopping calls recorder exactly once', (tester) async {
      await startWithFile(tester);
      await stopCapture(tester);

      expect(recorder.stopCalls, 1);
      expect(recorder.recording, isFalse);

      await closeMonitor(tester);
    });

    testWidgets('Normal stop retains captured audio', (tester) async {
      await startWithFile(tester);
      await stopCapture(tester);

      final bytes = await tester.runAsync(() async {
        return File(recorder.lastPath!).readAsBytes();
      });

      expect(bytes, recorder.recordingBytes);

      await closeMonitor(tester);
    });

    testWidgets('Normal stop opens the save dialog', (tester) async {
      await startWithFile(tester);
      await stopCapture(tester);

      expect(find.byType(Dialog), findsOneWidget);

      await closeMonitor(tester);
    });

    testWidgets('Null stop path recovers original file', (tester) async {
      recorder.returnNullOnStop = true;

      await startWithFile(tester);
      await stopCapture(tester);

      expect(recorder.recording, isFalse);

      expect(
        find.text('Current recording'),
        findsOneWidget,
      );

      expect(
        find.text('Save recording'),
        findsOneWidget,
      );

      expect(
        find.textContaining('Available audio has been recovered'),
        findsOneWidget,
      );

      expect(find.byType(Dialog), findsNothing);

      await closeMonitor(tester);
    });

    testWidgets('Recovered audio preserves original bytes', (tester) async {
      recorder.returnNullOnStop = true;

      await startWithFile(tester);
      await stopCapture(tester);

      final bytes = await tester.runAsync(() async {
        return File(recorder.lastPath!).readAsBytes();
      });

      expect(bytes, recorder.recordingBytes);

      await closeMonitor(tester);
    });

    testWidgets('Recovered audio prevents another recording', (tester) async {
      recorder.returnNullOnStop = true;

      await startWithFile(tester);
      await stopCapture(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      expect(button.onPressed, isNull);
      expect(recorder.startCalls, 1);

      await closeMonitor(tester);
    });

    testWidgets('Recovered audio provides discard option', (tester) async {
      recorder.returnNullOnStop = true;

      await startWithFile(tester);
      await stopCapture(tester);

      expect(
        find.text('Discard recording'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Missing audio file displays recovery warning', (tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      await stopCapture(tester);

      expect(
        find.textContaining(
          'No nonempty recording file could be recovered',
        ),
        findsOneWidget,
      );

      expect(
        find.text('Current recording'),
        findsNothing,
      );

      expect(find.byType(Dialog), findsNothing);

      await closeMonitor(tester);
    });

    testWidgets('Empty audio file is not offered for saving', (tester) async {
      recorder.recordingBytes = [];

      await startWithFile(tester);
      await stopCapture(tester);

      expect(
        find.textContaining(
          'No nonempty recording file could be recovered',
        ),
        findsOneWidget,
      );

      expect(
        find.text('Save recording'),
        findsNothing,
      );

      await closeMonitor(tester);
    });

    testWidgets('Missing file allows a new recording', (tester) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      await stopCapture(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      expect(button.onPressed, isNotNull);

      await closeMonitor(tester);
    });
  });

  group('Recorder interruptions and startup failures', () {
    Future<void> prepareCapture(
      WidgetTester tester, {
      bool delayStartup = false,
    }) async {
      recorder.createFileOnStart = false;

      if (delayStartup) {
        recorder.startupGate = Completer<void>();
      }

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.startCalls, 1);
      expect(recorder.lastPath, isNotNull);

      await tester.runAsync(() async {
        await File(recorder.lastPath!).writeAsBytes(
          recorder.recordingBytes,
          flush: true,
        );
      });
    }

    Future<void> waitForRecovery(
      WidgetTester tester,
    ) async {
      for (var i = 0; i < 100; i++) {
        await tester.pump(
          const Duration(milliseconds: 20),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        });

        await tester.pump();

        final recovered = find.text('Current recording').evaluate().isNotEmpty;

        final missingFile = find
            .textContaining(
              'No nonempty recording file could be recovered',
            )
            .evaluate()
            .isNotEmpty;

        if (recovered || missingFile) {
          await tester.pump(
            const Duration(milliseconds: 350),
          );
          return;
        }
      }

      fail(
        'Recording recovery did not complete. '
        'Recorder active: ${recorder.recording}, '
        'Stop calls: ${recorder.stopCalls}',
      );
    }

    Future<void> performRecorderEvent(
      WidgetTester tester,
      void Function() event,
    ) async {
      event();

      await tester.pump();

      await waitForRecovery(tester);
    }

    void expectRecoveredRecording() {
      expect(
        find.text('Current recording'),
        findsOneWidget,
      );

      expect(
        find.text('Save recording'),
        findsOneWidget,
      );

      expect(
        find.text('Discard recording'),
        findsOneWidget,
      );

      expect(find.byType(Dialog), findsNothing);
    }

    testWidgets('Native pause finalizes active recording', (tester) async {
      await prepareCapture(tester);

      await performRecorderEvent(
        tester,
        recorder.simulatePause,
      );

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Unexpected native stop recovers audio', (tester) async {
      await prepareCapture(tester);

      await performRecorderEvent(
        tester,
        recorder.simulateUnexpectedStop,
      );

      expect(recorder.recording, isFalse);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Interrupted recording preserves original bytes',
        (tester) async {
      await prepareCapture(tester);

      await performRecorderEvent(
        tester,
        recorder.simulatePause,
      );

      final bytes = await tester.runAsync(() async {
        return File(recorder.lastPath!).readAsBytes();
      });

      expect(bytes, recorder.recordingBytes);

      await closeMonitor(tester);
    });

    testWidgets('Interruption displays recovery warning', (tester) async {
      await prepareCapture(tester);

      await performRecorderEvent(
        tester,
        recorder.simulatePause,
      );

      expect(
        find.textContaining('Recording ended unexpectedly'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Pause during startup is not ignored', (tester) async {
      await prepareCapture(
        tester,
        delayStartup: true,
      );

      recorder.simulatePause();

      await tester.pump();

      recorder.releaseStartup();

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Unexpected stop during startup recovers audio',
        (tester) async {
      await prepareCapture(
        tester,
        delayStartup: true,
      );

      recorder.simulateUnexpectedStop();

      await tester.pump();

      recorder.releaseStartup();

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Startup failure recovers partial audio', (tester) async {
      recorder.failOnStart = true;

      await prepareCapture(
        tester,
        delayStartup: true,
      );

      await performRecorderEvent(
        tester,
        recorder.releaseStartup,
      );

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Startup failure without audio permits retry', (tester) async {
      recorder.createFileOnStart = false;
      recorder.failOnStart = true;
      recorder.startupGate = Completer<void>();

      await openMonitor(tester);
      await tapRecord(tester);

      await performRecorderEvent(
        tester,
        recorder.releaseStartup,
      );

      expect(recorder.recording, isFalse);

      expect(
        find.textContaining(
          'No nonempty recording file could be recovered',
        ),
        findsOneWidget,
      );

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      expect(button.onPressed, isNotNull);

      await closeMonitor(tester);
    });

    testWidgets('Stop failure retains active recording state', (tester) async {
      await prepareCapture(tester);

      recorder.failOnStop = true;

      await tester.tap(find.text('Stop recording'));
      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 350),
      );

      expect(recorder.recording, isTrue);
      expect(recorder.stopCalls, 1);

      expect(
        find.textContaining('The recorder is still active'),
        findsOneWidget,
      );

      expect(
        find.text('Stop recording'),
        findsOneWidget,
      );

      expect(find.byType(Dialog), findsNothing);

      await closeMonitor(tester);
    });

    testWidgets('Failed stop can be retried successfully', (tester) async {
      await prepareCapture(tester);

      recorder.failOnStop = true;

      await tester.tap(find.text('Stop recording'));
      await tester.pump();

      expect(recorder.recording, isTrue);

      recorder.failOnStop = false;

      await tester.runAsync(() async {
        await tester.tap(find.text('Stop recording'));

        await Future<void>.delayed(
          const Duration(milliseconds: 100),
        );
      });

      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 350),
      );

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 2);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Recorder stream error displays warning', (tester) async {
      await prepareCapture(tester);

      recorder.simulateStateError();

      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 350),
      );

      expect(
        find.textContaining(
          'Unable to monitor the recorder state',
        ),
        findsOneWidget,
      );

      expect(recorder.recording, isTrue);

      expect(
        find.text('Stop recording'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Repeated interruption events finalize only once',
        (tester) async {
      await prepareCapture(tester);

      await performRecorderEvent(
        tester,
        () {
          recorder.simulatePause();
          recorder.simulatePause();
          recorder.simulateUnexpectedStop();
        },
      );

      expect(recorder.stopCalls, 1);
      expect(recorder.recording, isFalse);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });
  });

  group('Application lifecycle and concurrency', () {
    Future<void> prepareCapture(
      WidgetTester tester, {
      bool delayStartup = false,
    }) async {
      recorder.createFileOnStart = false;

      if (delayStartup) {
        recorder.startupGate = Completer<void>();
      }

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.startCalls, 1);
      expect(recorder.lastPath, isNotNull);

      await tester.runAsync(() async {
        await File(recorder.lastPath!).writeAsBytes(
          recorder.recordingBytes,
          flush: true,
        );
      });
    }

    Future<void> changeLifecycle(
      WidgetTester tester,
      AppLifecycleState state,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(state);

      tester.binding.scheduleForcedFrame();

      await tester.pump();
    }

    Future<void> waitForRecovery(
      WidgetTester tester,
    ) async {
      for (var i = 0; i < 100; i++) {
        tester.binding.scheduleForcedFrame();

        await tester.pump(
          const Duration(milliseconds: 20),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        });

        tester.binding.scheduleForcedFrame();

        await tester.pump();

        if (find.text('Current recording').evaluate().isNotEmpty) {
          await tester.pump(
            const Duration(milliseconds: 350),
          );
          return;
        }
      }

      fail(
        'Lifecycle recovery did not complete. '
        'Recorder active: ${recorder.recording}, '
        'Stop calls: ${recorder.stopCalls}',
      );
    }

    void expectRecoveredRecording() {
      expect(
        find.text('Current recording'),
        findsOneWidget,
      );

      expect(
        find.text('Save recording'),
        findsOneWidget,
      );

      expect(
        find.text('Discard recording'),
        findsOneWidget,
      );

      expect(find.byType(Dialog), findsNothing);
    }

    testWidgets('Background transition finalizes recording', (tester) async {
      await prepareCapture(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Paused application finalizes recording', (tester) async {
      await prepareCapture(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.paused,
      );

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Inactive state alone does not stop capture', (tester) async {
      await prepareCapture(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.inactive,
      );

      expect(recorder.recording, isTrue);
      expect(recorder.stopCalls, 0);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expect(recorder.recording, isTrue);

      await closeMonitor(tester);
    });

    testWidgets('Background recovery preserves audio bytes', (tester) async {
      await prepareCapture(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      await waitForRecovery(tester);

      final bytes = await tester.runAsync(() async {
        return File(recorder.lastPath!).readAsBytes();
      });

      expect(bytes, recorder.recordingBytes);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      await closeMonitor(tester);
    });

    testWidgets('Returning to foreground does not restart capture',
        (tester) async {
      await prepareCapture(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      await waitForRecovery(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expect(recorder.startCalls, 1);
      expect(recorder.recording, isFalse);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Background during startup finalizes capture', (tester) async {
      await prepareCapture(
        tester,
        delayStartup: true,
      );

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      recorder.releaseStartup();

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Returning during delayed startup preserves interruption',
        (tester) async {
      await prepareCapture(
        tester,
        delayStartup: true,
      );

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      recorder.releaseStartup();

      await waitForRecovery(tester);

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Repeated lifecycle events finalize only once', (tester) async {
      await prepareCapture(tester);

      recorder.stopGate = Completer<void>();

      await changeLifecycle(
        tester,
        AppLifecycleState.inactive,
      );

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      await changeLifecycle(
        tester,
        AppLifecycleState.paused,
      );

      expect(recorder.stopCalls, 1);

      recorder.releaseStop();

      await waitForRecovery(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      expect(recorder.stopCalls, 1);
      expectRecoveredRecording();

      await closeMonitor(tester);
    });

    testWidgets('Idle background transition does not stop recorder',
        (tester) async {
      await openMonitor(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      expect(recorder.startCalls, 0);
      expect(recorder.stopCalls, 0);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      await closeMonitor(tester);
    });

    testWidgets('Record button is disabled outside foreground', (tester) async {
      await openMonitor(tester);

      await changeLifecycle(
        tester,
        AppLifecycleState.hidden,
      );

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      expect(button.onPressed, isNull);
      expect(recorder.startCalls, 0);

      await changeLifecycle(
        tester,
        AppLifecycleState.resumed,
      );

      final resumedButton = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      expect(resumedButton.onPressed, isNotNull);

      await closeMonitor(tester);
    });

    testWidgets('Overlapping start requests are rejected', (tester) async {
      recorder.createFileOnStart = false;
      recorder.startupGate = Completer<void>();

      await openMonitor(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Record audio',
        ),
      );

      final start = button.onPressed!;

      start();
      start();
      start();

      await tester.pump();

      expect(recorder.startCalls, 1);
      expect(recorder.permissionCalls, 1);

      recorder.releaseStartup();

      await tester.pump();
      await tester.pump();

      expect(recorder.recording, isTrue);

      await closeMonitor(tester);
    });

    testWidgets('Overlapping stop requests are rejected', (tester) async {
      await prepareCapture(tester);

      recorder.stopGate = Completer<void>();
      recorder.returnNullOnStop = true;

      final button = tester.widget<FilledButton>(
        find.widgetWithText(
          FilledButton,
          'Stop recording',
        ),
      );

      final stop = button.onPressed!;

      stop();
      stop();
      stop();

      await tester.pump();

      expect(recorder.stopCalls, 1);

      recorder.releaseStop();

      await waitForRecovery(tester);

      expect(recorder.stopCalls, 1);
      expect(recorder.recording, isFalse);

      expectRecoveredRecording();

      await closeMonitor(tester);
    });
  });

  group('Recording quality selection', () {
    AudioCaptureModeSelector selector(
      WidgetTester tester,
    ) {
      return tester.widget<AudioCaptureModeSelector>(
        find.byType(AudioCaptureModeSelector),
      );
    }

    Future<void> selectResearch(
      WidgetTester tester,
    ) async {
      final option = find.text(
        'Research-quality recording',
      );

      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
    }

    Future<void> selectStandard(
      WidgetTester tester,
    ) async {
      final option = find.text(
        'Standard recording',
      );

      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
    }

    Future<void> startResearchCapture(
      WidgetTester tester,
    ) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await selectResearch(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.startCalls, 1);
      expect(recorder.recording, isTrue);
    }

    testWidgets('Standard mode is selected by default', (tester) async {
      await openMonitor(tester);

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.standard,
      );

      expect(selector(tester).enabled, isTrue);
      expect(find.text('AAC / M4A'), findsOneWidget);
      expect(find.text('0.96 MB/min'), findsOneWidget);

      await closeMonitor(tester);
    });

    testWidgets('Research mode updates selected configuration', (tester) async {
      await openMonitor(tester);
      await selectResearch(tester);

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      expect(
        find.text('16-bit PCM WAV'),
        findsOneWidget,
      );

      expect(find.text('44100 Hz'), findsOneWidget);
      expect(find.text('Mono'), findsOneWidget);

      await closeMonitor(tester);
    });

    testWidgets('Research mode displays estimated storage', (tester) async {
      await openMonitor(tester);
      await selectResearch(tester);

      expect(
        find.text('5.29 MB/min'),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Research mode displays device limitations', (tester) async {
      await openMonitor(tester);
      await selectResearch(tester);

      expect(
        find.textContaining(
          'Actual recording properties depend on your device.',
        ),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Research mode clarifies enrollment status', (tester) async {
      await openMonitor(tester);
      await selectResearch(tester);

      expect(
        find.textContaining(
          'does not enroll you in a research study.',
        ),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('User can switch back to standard mode', (tester) async {
      await openMonitor(tester);
      await selectResearch(tester);
      await selectStandard(tester);

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.standard,
      );

      expect(find.text('AAC / M4A'), findsOneWidget);
      expect(find.text('0.96 MB/min'), findsOneWidget);

      expect(
        find.text('16-bit PCM WAV'),
        findsNothing,
      );

      await closeMonitor(tester);
    });

    testWidgets('Research capture checks WAV encoder support', (tester) async {
      await startResearchCapture(tester);

      expect(
        recorder.lastCheckedEncoder,
        AudioEncoder.wav,
      );

      expect(recorder.encoderChecks, 1);

      await closeMonitor(tester);
    });

    testWidgets('Research capture requests WAV configuration', (tester) async {
      await startResearchCapture(tester);

      final config = recorder.lastConfig!;

      expect(config.encoder, AudioEncoder.wav);
      expect(config.sampleRate, 44100);
      expect(config.numChannels, 1);

      await closeMonitor(tester);
    });

    testWidgets('Research capture requests no audio enhancement',
        (tester) async {
      await startResearchCapture(tester);

      final config = recorder.lastConfig!;

      expect(config.autoGain, isFalse);
      expect(config.echoCancel, isFalse);
      expect(config.noiseSuppress, isFalse);

      await closeMonitor(tester);
    });

    testWidgets('Research capture uses WAV file extension', (tester) async {
      await startResearchCapture(tester);

      expect(
        recorder.lastPath,
        endsWith('.wav'),
      );

      await closeMonitor(tester);
    });

    testWidgets('Unsupported WAV encoder does not fall back to AAC',
        (tester) async {
      recorder.encoderSupported = false;

      await openMonitor(tester);
      await selectResearch(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(
        recorder.lastCheckedEncoder,
        AudioEncoder.wav,
      );

      expect(recorder.encoderChecks, 1);
      expect(recorder.startCalls, 0);
      expect(recorder.recording, isFalse);

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      expect(selector(tester).enabled, isTrue);

      expect(
        find.textContaining(
          'selected recording format is not supported',
        ),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Quality cannot change during active recording',
        (tester) async {
      await startResearchCapture(tester);

      expect(selector(tester).enabled, isFalse);

      final standardOption = find.text(
        'Standard recording',
      );

      await tester.ensureVisible(standardOption);
      await tester.tap(standardOption);
      await tester.pump();

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      expect(
        recorder.lastConfig!.encoder,
        AudioEncoder.wav,
      );

      expect(
        find.textContaining(
          'Finish your current audio activity',
        ),
        findsOneWidget,
      );

      await closeMonitor(tester);
    });

    testWidgets('Quality cannot change during delayed startup', (tester) async {
      recorder.createFileOnStart = false;
      recorder.startupGate = Completer<void>();

      await openMonitor(tester);
      await selectResearch(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(selector(tester).enabled, isFalse);

      selector(tester).onChanged(
        AudioCaptureMode.standard,
      );

      await tester.pump();

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      recorder.releaseStartup();

      await tester.pump();
      await tester.pump();

      expect(recorder.recording, isTrue);
      expect(selector(tester).enabled, isFalse);

      await closeMonitor(tester);
    });

    testWidgets('Quality cannot change during finalization', (tester) async {
      await startResearchCapture(tester);

      recorder.stopGate = Completer<void>();

      final stopButton = find.text(
        'Stop recording',
      );

      await tester.ensureVisible(stopButton);
      await tester.tap(stopButton);
      await tester.pump();

      expect(recorder.stopCalls, 1);
      expect(selector(tester).enabled, isFalse);

      selector(tester).onChanged(
        AudioCaptureMode.standard,
      );

      await tester.pump();

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      recorder.releaseStop();

      for (var i = 0; i < 100; i++) {
        await tester.pump(
          const Duration(milliseconds: 20),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        });

        await tester.pump();

        if (selector(tester).enabled) {
          break;
        }
      }

      expect(recorder.recording, isFalse);
      expect(selector(tester).enabled, isTrue);

      await closeMonitor(tester);
    });

    testWidgets('Recovered unsaved audio locks quality selection',
        (tester) async {
      await startResearchCapture(tester);

      await tester.runAsync(() async {
        await File(recorder.lastPath!).writeAsBytes(
          recorder.recordingBytes,
          flush: true,
        );
      });

      recorder.simulatePause();

      for (var i = 0; i < 100; i++) {
        await tester.pump(
          const Duration(milliseconds: 20),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        });

        await tester.pump();

        if (find.text('Save recording').evaluate().isNotEmpty) {
          break;
        }
      }

      expect(recorder.recording, isFalse);

      expect(
        find.text('Save recording'),
        findsOneWidget,
      );

      expect(selector(tester).enabled, isFalse);

      selector(tester).onChanged(
        AudioCaptureMode.standard,
      );

      await tester.pump();

      expect(
        selector(tester).selectedMode,
        AudioCaptureMode.research,
      );

      await closeMonitor(tester);
    });
  });

  group('Pregnancy association regression', () {
    Future<void> startCapture(
      WidgetTester tester,
    ) async {
      recorder.createFileOnStart = false;

      await openMonitor(tester);
      await tapRecord(tester);
      await tester.pump();

      expect(recorder.recording, isTrue);

      await tester.runAsync(() async {
        await File(recorder.lastPath!).writeAsBytes(
          recorder.recordingBytes,
          flush: true,
        );
      });
    }

    Future<void> waitForWidget(
      WidgetTester tester,
      Finder finder,
    ) async {
      for (var i = 0; i < 100; i++) {
        await tester.pump(
          const Duration(milliseconds: 20),
        );

        await tester.runAsync(() async {
          await Future<void>.delayed(
            const Duration(milliseconds: 10),
          );
        });

        await tester.pump();

        if (finder.evaluate().isNotEmpty) {
          await tester.pump(
            const Duration(milliseconds: 350),
          );
          return;
        }
      }

      fail('Expected widget did not appear: $finder');
    }

    Future<void> stopAndOpenDialog(
      WidgetTester tester,
    ) async {
      final button = find.text('Stop recording');

      await tester.ensureVisible(button);
      await tester.tap(button);

      await waitForWidget(
        tester,
        find.byType(SaveRecordingDialog),
      );
    }

    SaveRecordingDialog saveDialog(
      WidgetTester tester,
    ) {
      return tester.widget<SaveRecordingDialog>(
        find.byType(SaveRecordingDialog),
      );
    }

    testWidgets('Current pregnancy is suggested when saving', (tester) async {
      final pregnancy = await tester.runAsync(() async {
        return pregnancyStorage.createPregnancy(
          name: 'Test pregnancy',
          expectedBabyCount: 1,
        );
      });

      expect(pregnancy, isNotNull);

      await startCapture(tester);
      await stopAndOpenDialog(tester);

      expect(
        saveDialog(tester).suggestedPregnancyId,
        pregnancy!.id,
      );

      expect(
        saveDialog(tester).pregnancyStorageService,
        same(pregnancyStorage),
      );

      await closeMonitor(tester);
    });

    testWidgets('No current pregnancy gives no suggestion', (tester) async {
      expect(
        pregnancyStorage.currentPregnancyId,
        isNull,
      );

      await startCapture(tester);
      await stopAndOpenDialog(tester);

      expect(
        saveDialog(tester).suggestedPregnancyId,
        isNull,
      );

      await closeMonitor(tester);
    });

    testWidgets('Pregnancy change preserves original suggestion',
        (tester) async {
      final original = await tester.runAsync(() async {
        return pregnancyStorage.createPregnancy(
          name: 'Original pregnancy',
          expectedBabyCount: 1,
        );
      });

      expect(original, isNotNull);

      await startCapture(tester);

      final replacement = await tester.runAsync(() async {
        return pregnancyStorage.createPregnancy(
          name: 'New pregnancy',
          expectedBabyCount: 2,
          archiveCurrentPregnancy: true,
        );
      });

      expect(replacement, isNotNull);

      expect(
        pregnancyStorage.currentPregnancyId,
        replacement!.id,
      );

      await stopAndOpenDialog(tester);

      expect(
        saveDialog(tester).suggestedPregnancyId,
        original!.id,
      );

      await closeMonitor(tester);
    });

    testWidgets('Interrupted capture retains pregnancy suggestion',
        (tester) async {
      final pregnancy = await tester.runAsync(() async {
        return pregnancyStorage.createPregnancy(
          name: 'Interrupted capture pregnancy',
          expectedBabyCount: 1,
        );
      });

      expect(pregnancy, isNotNull);

      await startCapture(tester);

      recorder.simulatePause();

      await waitForWidget(
        tester,
        find.text('Current recording'),
      );

      expect(recorder.recording, isFalse);
      expect(recorder.stopCalls, 1);

      final saveButton = find.text('Save recording');

      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);

      await waitForWidget(
        tester,
        find.byType(SaveRecordingDialog),
      );

      expect(
        saveDialog(tester).suggestedPregnancyId,
        pregnancy!.id,
      );

      await closeMonitor(tester);
    });
  });
}
