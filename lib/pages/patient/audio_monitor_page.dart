import '../../services/pregnancy_storage_service.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../models/audio/audio_capture_config.dart';
import '../../models/audio/audio_capture_end_reason.dart';
import '../../models/audio/audio_metadata.dart';
import '../../models/audio/imported_audio.dart';
import '../../models/audio/audio_import_exception.dart';
import '../../services/audio/external_audio_import_service.dart';
import '../../models/audio/audio_source.dart' as capture_source;
import '../../widgets/audio/audio_capture_mode_selector.dart';
import '../../widgets/audio/audio_metadata_panel.dart';
import '../../widgets/audio/audio_waveform_preview.dart';
import '../../widgets/audio/advanced_audio_analysis_panel.dart';
import '../../widgets/audio/live_amplitude_widget.dart';
import '../../core/audio/live_amplitude_buffer.dart';
import '../../services/recording_storage_service.dart';
import '../../services/audio/audio_recorder_interface.dart';
import '../../services/audio/native_audio_recorder.dart';
import '../../services/audio/audio_player_interface.dart';
import '../../services/audio/native_audio_player.dart';
import '../../widgets/save_recording_dialog.dart';
import 'saved_recordings_page.dart';

class AudioMonitorPage extends StatefulWidget {
  const AudioMonitorPage({
    super.key,
    this.recorder,
    this.player,
    this.storageService,
    this.pregnancyStorageService,
    this.temporaryDirectoryProvider,
  });

  final AudioRecorderInterface? recorder;

  final AudioPlayerInterface? player;

  final RecordingStorageService? storageService;
  final PregnancyStorageService? pregnancyStorageService;

  final Future<Directory> Function()? temporaryDirectoryProvider;

  @override
  State<AudioMonitorPage> createState() => _AudioMonitorPageState();
}

class _AudioMonitorPageState extends State<AudioMonitorPage>
    with WidgetsBindingObserver {
  // --------------------------------------------------
  // Audio and storage services
  // --------------------------------------------------

  late final AudioRecorderInterface _recorder;
  late final AudioPlayerInterface _player;

  late final RecordingStorageService _storageService;
  late final PregnancyStorageService _pregnancyStorage;
  late final ExternalAudioImportService _externalImportService;

  ImportedAudio? _pendingImportedAudio;

  final Stopwatch _recordingStopwatch = Stopwatch();

  // --------------------------------------------------
  // Recording and playback state
  // --------------------------------------------------

  AudioCaptureMode _selectedCaptureMode = AudioCaptureMode.standard;

  AudioCaptureConfig get _selectedCaptureConfig =>
      _selectedCaptureMode == AudioCaptureMode.research
          ? AudioCaptureConfig.research
          : AudioCaptureConfig.standard;

  bool _isRecording = false;
  bool _isPlaying = false;
  bool _isStartingRecording = false;
  bool _nativeStartPending = false;
  bool _isStoppingRecording = false;
  bool _isLoadingAudio = false;
  bool _isPickingAudio = false;
  bool _hasUnsavedRecording = false;

  String? _filePath;
  String? _recordingName;

  DateTime? _recordingStartedAt;
  Duration _recordingDuration = Duration.zero;

  SaveRecordingResult? _pendingSaveResult;

  String? _capturePregnancyId;

  AudioMetadata? _pendingAudioMetadata;

  AudioCaptureEndReason? _interruptionReason;
  DateTime? _interruptionDetectedAt;
  bool _captureStopFailed = false;
  bool _captureStartFailed = false;

  AppLifecycleState? _appLifecycleState;
  bool _backgroundStopRequested = false;
  DateTime? _backgroundInterruptionAt;

  bool get _isAppForeground => _appLifecycleState == AppLifecycleState.resumed;
  AudioMetadata? _currentAudioMetadata;

  bool get _hasMeasuredDuration =>
      _currentAudioMetadata?.hasSuccessfulInspection == true &&
      _currentAudioMetadata?.duration != null;

  // --------------------------------------------------
  // Visualization
  // --------------------------------------------------

  Timer? _timer;

  final LiveAmplitudeBuffer _liveAmplitudeBuffer = LiveAmplitudeBuffer();

  bool _amplitudeRequestInProgress = false;
  bool _amplitudeUnavailable = false;
  int _amplitudeSession = 0;

  bool get _canMonitorAmplitude =>
      mounted &&
      _isRecording &&
      !_isStartingRecording &&
      !_isStoppingRecording &&
      !_backgroundStopRequested &&
      _interruptionReason == null &&
      _isAppForeground;

  StreamSubscription<PlayerState>? _playerSubscription;
  StreamSubscription<RecordState>? _recorderSubscription;

  bool get _isBusy =>
      _isStartingRecording ||
      _isStoppingRecording ||
      _isLoadingAudio ||
      _isPickingAudio;

  // --------------------------------------------------
  // Initialization
  // --------------------------------------------------

  @override
  void initState() {
    super.initState();

    _pregnancyStorage =
        widget.pregnancyStorageService ?? PregnancyStorageService();

    _recorder = widget.recorder ?? NativeAudioRecorder();

    _player = widget.player ?? NativeAudioPlayer();

    _storageService = widget.storageService ?? RecordingStorageService();

    _externalImportService = ExternalAudioImportService(
      temporaryDirectoryProvider: widget.temporaryDirectoryProvider,
    );

    _appLifecycleState = WidgetsBinding.instance.lifecycleState;

    WidgetsBinding.instance.addObserver(this);

    _recorderSubscription = _recorder.onStateChanged().listen(
      _handleRecorderState,
      onError: (Object error) {
        if (!mounted) return;

        debugPrint(
          'Recorder state monitoring failed: '
          '${error.runtimeType}',
        );

        if (_isRecording) {
          _showMessage(
            'Unable to monitor the recorder state. '
            'Please stop and review your recording.',
          );
        }
      },
    );

    _playerSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;

      if (state.processingState == ProcessingState.completed) {
        _timer?.cancel();

        setState(() {
          _isPlaying = false;
        });
      }
    });
  }

  // --------------------------------------------------
  // User feedback
  // --------------------------------------------------

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (!mounted) return;

    setState(() {
      _appLifecycleState = state;
    });

    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      if (_isRecording || _nativeStartPending) {
        _backgroundStopRequested = true;
        _backgroundInterruptionAt ??= DateTime.now().toUtc();

        _recordingStopwatch.stop();
        _timer?.cancel();

        if (_isRecording && !_isStartingRecording && !_isStoppingRecording) {
          unawaited(_finalizeBackgroundRecording());
        }
      }

      return;
    }

    if (state == AppLifecycleState.resumed &&
        _isRecording &&
        _backgroundStopRequested &&
        !_isStartingRecording &&
        !_isStoppingRecording) {
      unawaited(_finalizeBackgroundRecording());
    }
  }

  Future<void> _finalizeBackgroundRecording() async {
    try {
      await _stopRecording(interrupted: true);
    } catch (e) {
      debugPrint(
        'Background recording finalization failed: '
        '${e.runtimeType}',
      );

      _showMessage(
        'Unable to finalize the interrupted recording. '
        'Please try stopping again.',
      );
    }
  }

  void _handleRecorderState(RecordState state) {
    if (!mounted || _isStoppingRecording) {
      return;
    }

    if (state != RecordState.pause && state != RecordState.stop) {
      return;
    }

    if (_nativeStartPending) {
      _rememberInterruption(state);
      _recordingStopwatch.stop();
      return;
    }

    if (!_isRecording || _isStartingRecording) {
      return;
    }

    if (state == RecordState.pause || state == RecordState.stop) {
      _recordingStopwatch.stop();
      _timer?.cancel();

      _rememberInterruption(state);

      unawaited(
        _stopRecording(interrupted: true),
      );
    }
  }

  void _rememberInterruption(RecordState state) {
    _interruptionReason ??= state == RecordState.pause
        ? AudioCaptureEndReason.recorderPaused
        : AudioCaptureEndReason.recorderStopped;

    _interruptionDetectedAt ??= DateTime.now().toUtc();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // --------------------------------------------------
  // Duration formatting
  // --------------------------------------------------

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;

    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }

    return '$minutes:$seconds';
  }

  // --------------------------------------------------
  // Recording timer
  // --------------------------------------------------

  Future<void> _pollMicrophoneAmplitude() async {
    if (!_canMonitorAmplitude || _amplitudeRequestInProgress) {
      return;
    }

    final session = _amplitudeSession;
    _amplitudeRequestInProgress = true;

    try {
      final amplitude = await _recorder.getAmplitude();

      if (!_canMonitorAmplitude || session != _amplitudeSession) {
        return;
      }

      setState(() {
        _amplitudeUnavailable = !_liveAmplitudeBuffer.add(amplitude.current);
      });
    } catch (_) {
      if (!_canMonitorAmplitude || session != _amplitudeSession) {
        return;
      }

      setState(() {
        _amplitudeUnavailable = true;
      });
    } finally {
      _amplitudeRequestInProgress = false;
    }
  }

  /// Refreshes elapsed time and microphone levels.
  void _startRecordingTimer() {
    _timer?.cancel();

    _amplitudeSession++;
    _liveAmplitudeBuffer.clear();
    _amplitudeUnavailable = false;

    _timer = Timer.periodic(
      const Duration(milliseconds: 100),
      (timer) {
        if (!mounted || !_isRecording) {
          timer.cancel();
          return;
        }

        if (_canMonitorAmplitude) {
          unawaited(_pollMicrophoneAmplitude());
        }

        setState(() {});
      },
    );
  }

  // --------------------------------------------------
  // Start recording
  // --------------------------------------------------

  Future<void> _startRecording() async {
    if (!_isAppForeground) {
      return;
    }

    if (_isRecording || _isPlaying || _isBusy || _hasUnsavedRecording) {
      return;
    }

    final captureConfig = _selectedCaptureConfig;
    String? attemptedPath;

    setState(() {
      _isStartingRecording = true;
    });

    try {
      final hasPermission = await _recorder.hasPermission();

      if (!mounted) return;

      if (!hasPermission) {
        _showMessage(
          'Microphone access is required to record audio. '
          'Please check your device settings.',
        );

        return;
      }

      final encoderSupported = await _recorder.isEncoderSupported(
        captureConfig.encoder,
      );

      if (!mounted) return;

      if (!encoderSupported) {
        _showMessage(
          'The selected recording format is not supported '
          'on this device. Please choose another recording quality.',
        );
        return;
      }

      final directory =
          await (widget.temporaryDirectoryProvider ?? getTemporaryDirectory)();

      final path = '${directory.path}/audio_'
          '${DateTime.now().microsecondsSinceEpoch}.'
          '${captureConfig.fileExtension}';

      if (!mounted) return;

      if (!_isAppForeground) {
        _showMessage(
          'Return to SoundScope before starting a recording.',
        );
        return;
      }

      _recordingStartedAt = DateTime.now();

      _interruptionReason = null;
      _interruptionDetectedAt = null;
      _captureStopFailed = false;
      _captureStartFailed = false;
      _backgroundStopRequested = false;
      _backgroundInterruptionAt = null;

      _pendingAudioMetadata = AudioMetadata(
        source: capture_source.AudioSource.microphone,
        originalFileName: path.split(Platform.pathSeparator).last,
        acquiredAt: _recordingStartedAt,
        requestedSettings: captureConfig.toJson(),
      );

      _recordingStopwatch
        ..reset()
        ..start();

      // Snapshot the pregnancy before native capture begins.
      _capturePregnancyId = _pregnancyStorage.currentPregnancyId;

      attemptedPath = path;
      _nativeStartPending = true;

      await _recorder.start(
        captureConfig.toRecordConfig(),
        path: path,
      );

      if (!mounted) return;

      setState(() {
        _isRecording = true;
        _filePath = path;
        _recordingName = null;
        _currentAudioMetadata = null;
        _recordingDuration = Duration.zero;
        _pendingSaveResult = null;
      });

      try {
        final paused = await _recorder.isPaused();
        final active = await _recorder.isRecording();

        if (!mounted) return;

        if (paused) {
          _rememberInterruption(RecordState.pause);
        } else if (!active) {
          _rememberInterruption(RecordState.stop);
        }
      } catch (e) {
        debugPrint(
          'Recorder startup verification failed: '
          '${e.runtimeType}',
        );

        _showMessage(
          'Unable to verify the recorder state. '
          'Please stop and review your recording.',
        );
      }

      if (!mounted) return;

      _nativeStartPending = false;

      if (_backgroundStopRequested || !_isAppForeground) {
        _backgroundStopRequested = true;
        _backgroundInterruptionAt ??= DateTime.now().toUtc();
      }

      if (_interruptionReason != null || _backgroundStopRequested) {
        _recordingStopwatch.stop();

        setState(() {
          _isStartingRecording = false;
        });

        await _stopRecording(interrupted: true);
        return;
      }

      _startRecordingTimer();
    } catch (e) {
      _recordingStopwatch.stop();
      debugPrint(
        'Audio recording failed: ${e.runtimeType}',
      );

      if (!mounted) return;

      if (_nativeStartPending && attemptedPath != null) {
        _captureStartFailed = true;
        _nativeStartPending = false;

        setState(() {
          _isRecording = true;
          _isStartingRecording = false;
          _filePath = attemptedPath;
          _recordingName = null;
          _currentAudioMetadata = null;
          _recordingDuration = Duration.zero;
          _pendingSaveResult = null;
        });

        await _stopRecording(interrupted: true);
        return;
      }

      _showMessage(
        'Unable to start recording. Please try again.',
      );
    } finally {
      _nativeStartPending = false;

      if (mounted) {
        setState(() {
          _isStartingRecording = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Stop recording
  // --------------------------------------------------

  Future<void> _stopRecording({
    bool interrupted = false,
  }) async {
    if (!_isRecording || _isStoppingRecording) {
      return;
    }

    final originalPath = _filePath;

    _amplitudeSession++;

    setState(() {
      _isStoppingRecording = true;
    });

    String? returnedPath;
    bool stopFailed = false;

    try {
      try {
        returnedPath = await _recorder.stop();
      } catch (e) {
        stopFailed = true;
        _captureStopFailed = true;

        debugPrint(
          'Stopping recording failed: ${e.runtimeType}',
        );

        bool stillActive;

        try {
          stillActive =
              await _recorder.isRecording() || await _recorder.isPaused();
        } catch (_) {
          _showMessage(
            'Unable to confirm that recording stopped. '
            'Please try stopping again.',
          );
          return;
        }

        if (stillActive) {
          _showMessage(
            'The recorder is still active. '
            'Please try stopping again.',
          );
          return;
        }
      }

      _recordingStopwatch.stop();
      _timer?.cancel();

      final elapsed = _recordingStopwatch.elapsed;
      final captureEndedAt = DateTime.now().toUtc();

      final recoveredPath = await _findRecoverableAudio(
        returnedPath: returnedPath,
        originalPath: originalPath,
      );

      if (!mounted) return;

      if (recoveredPath != null) {
        _finalizeCaptureMetadata(
          captureEndedAt: captureEndedAt,
          returnedPath: returnedPath,
          recoveredPath: recoveredPath,
        );
      }

      setState(() {
        _isRecording = false;
        _recordingDuration = elapsed;
        _filePath = recoveredPath;
        _hasUnsavedRecording = recoveredPath != null;

        if (recoveredPath == null) {
          _capturePregnancyId = null;
          _pendingAudioMetadata = null;
          _pendingSaveResult = null;
          _recordingStartedAt = null;
        }
      });

      if (recoveredPath == null) {
        _showMessage(
          'No nonempty recording file could be recovered.',
        );
        return;
      }

      if (interrupted ||
          stopFailed ||
          _pendingAudioMetadata?.requiresCaptureReview == true) {
        _showMessage(
          'Recording ended unexpectedly. '
          'Available audio has been recovered. '
          'Please review it before saving.',
        );

        return;
      }

      await _showSaveRecordingDialog();
    } finally {
      if (mounted) {
        setState(() {
          _isStoppingRecording = false;
        });
      }
    }
  }

  void _finalizeCaptureMetadata({
    required DateTime captureEndedAt,
    required String? returnedPath,
    required String recoveredPath,
  }) {
    final metadata = _pendingAudioMetadata;

    if (metadata == null) return;

    final reason = _captureStartFailed
        ? AudioCaptureEndReason.startupFailure
        : _interruptionReason ??
            (_captureStopFailed
                ? AudioCaptureEndReason.stopFailure
                : _backgroundStopRequested
                    ? AudioCaptureEndReason.unknown
                    : AudioCaptureEndReason.userStopped);

    final usedFallbackPath =
        returnedPath == null || returnedPath != recoveredPath;

    final wasRecovered = usedFallbackPath ||
        _captureStartFailed ||
        _captureStopFailed ||
        _backgroundStopRequested ||
        _interruptionReason != null;

    final warnings = <String>[
      if (_backgroundStopRequested)
        'Recording was finalized after SoundScope '
            'left the foreground.',
      if (_captureStartFailed)
        'The recorder failed to confirm successful startup.',
      if (_interruptionReason != null)
        'The recorder was interrupted during capture.',
      if (_captureStopFailed) 'A recording finalization attempt failed.',
      if (usedFallbackPath)
        'Audio was recovered using the original temporary file.',
    ];

    _pendingAudioMetadata = AudioMetadata.fromJson({
      ...metadata.toJson(),
      'captureEndReason': reason.name,
      'captureEndedAt': captureEndedAt.toIso8601String(),
      'interruptionDetectedAt':
          (_interruptionDetectedAt ?? _backgroundInterruptionAt)
              ?.toIso8601String(),
      'wasRecovered': wasRecovered,
      'captureWarning': warnings.isEmpty ? null : warnings.join(' '),
    });
  }

  Future<String?> _findRecoverableAudio({
    required String? returnedPath,
    required String? originalPath,
  }) async {
    final candidates = <String>{
      if (returnedPath != null && returnedPath.isNotEmpty) returnedPath,
      if (originalPath != null && originalPath.isNotEmpty) originalPath,
    };

    for (final path in candidates) {
      try {
        final file = File(path);

        if (await file.exists() && await file.length() > 0) {
          return path;
        }
      } catch (e) {
        debugPrint(
          'Audio recovery check failed: ${e.runtimeType}',
        );
      }
    }

    return null;
  }

  // --------------------------------------------------
  // Recording naming dialog
  // --------------------------------------------------

  Future<void> _showSaveRecordingDialog() async {
    if (_filePath == null || !_hasUnsavedRecording || !mounted) {
      return;
    }

    final result = await showDialog<SaveRecordingResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => SaveRecordingDialog(
        suggestedPregnancyId: _capturePregnancyId,
        pregnancyStorageService: _pregnancyStorage,
      ),
    );

    if (!mounted || result == null) return;

    if (result.discard) {
      await _discardRecording();
      return;
    }

    _pendingSaveResult = result;

    await _saveRecording(result);
  }

  // --------------------------------------------------
  // Save recording permanently
  // --------------------------------------------------

  Future<void> _saveRecording(
    SaveRecordingResult result,
  ) async {
    final path = _filePath;
    final importedAudio = _pendingImportedAudio;

    if (path == null || !_hasUnsavedRecording) {
      return;
    }

    try {
      final recording = await _storageService.saveRecording(
        sourcePath: path,
        createdAt:
            importedAudio?.importedAt ?? _recordingStartedAt ?? DateTime.now(),
        duration: _recordingDuration,
        name: result.name,
        notes: result.notes,
        isFavorite: result.isFavorite,
        pregnancyId: result.pregnancyId,
        babyIds: result.babyIds,
        audioMetadata: _pendingAudioMetadata,
      );

      final savedPath = await _storageService.getRecordingPath(
        recording,
      );

      if (!mounted) return;

      setState(() {
        _filePath = savedPath;
        _recordingName = recording.name;
        _currentAudioMetadata = recording.audioMetadata;
        _recordingDuration = recording.effectiveDuration;
        _hasUnsavedRecording = false;
        _pendingImportedAudio = null;
        _capturePregnancyId = null;
        _pendingSaveResult = null;
        _pendingAudioMetadata = null;
      });

      // Remove the temporary copy after saving.

      try {
        if (importedAudio != null) {
          await _externalImportService.discardImport(
            importedAudio,
          );
        } else {
          final temporaryFile = File(path);

          if (path != savedPath && await temporaryFile.exists()) {
            await temporaryFile.delete();
          }
        }
      } catch (e) {
        debugPrint(
          'Temporary file cleanup failed: '
          '${e.runtimeType}',
        );
      }

      _showMessage(
        'Recording saved: ${recording.name}',
      );
    } catch (e) {
      debugPrint(
        'Saving recording failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to save your recording. '
        'Please try again.',
      );
    }
  }

  // --------------------------------------------------
  // Retry saving an unsaved recording
  // --------------------------------------------------

  Future<void> _retrySaveRecording() async {
    if (_isBusy || !_hasUnsavedRecording) {
      return;
    }

    setState(() {
      _isStoppingRecording = true;
    });

    try {
      final result = _pendingSaveResult;

      if (result != null) {
        await _saveRecording(result);
      } else {
        await _showSaveRecordingDialog();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStoppingRecording = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Discard an unsaved recording
  // --------------------------------------------------

  Future<void> _discardRecording() async {
    if (!_hasUnsavedRecording) return;

    final path = _filePath;
    final importedAudio = _pendingImportedAudio;

    try {
      await _player.stop();

      if (importedAudio != null) {
        await _externalImportService.discardImport(
          importedAudio,
        );
      } else if (path != null) {
        final temporaryFile = File(path);

        if (await temporaryFile.exists()) {
          await temporaryFile.delete();
        }
      }

      if (!mounted) return;

      setState(() {
        _filePath = null;
        _pendingImportedAudio = null;
        _recordingName = null;
        _recordingStartedAt = null;
        _capturePregnancyId = null;
        _pendingAudioMetadata = null;
        _currentAudioMetadata = null;
        _recordingDuration = Duration.zero;
        _hasUnsavedRecording = false;
        _pendingSaveResult = null;
        _isPlaying = false;

        _recordingStopwatch.reset();
      });

      _showMessage('Recording discarded.');
    } catch (e) {
      debugPrint(
        'Discarding recording failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to discard the recording. '
        'Please try again.',
      );
    }
  }

  // --------------------------------------------------
  // Confirm discarding an unsaved recording
  // --------------------------------------------------

  Future<void> _confirmDiscardRecording() async {
    if (_isBusy || _isPlaying || !_hasUnsavedRecording) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          title: const Text(
            'Discard this recording?',
          ),
          content: const Text(
            'This recording will not be saved. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Discard recording'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isStoppingRecording = true;
    });

    try {
      await _discardRecording();
    } finally {
      if (mounted) {
        setState(() {
          _isStoppingRecording = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Import an existing audio file
  // --------------------------------------------------

  Future<void> _pickAudioFile() async {
    if (_isBusy || _isRecording || _isPlaying || _hasUnsavedRecording) {
      return;
    }

    setState(() {
      _isPickingAudio = true;
    });

    ImportedAudio? preparedImport;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
        withData: false,
      );

      if (!mounted || result == null) return;

      final selectedFile = result.files.single;
      final path = selectedFile.path;

      if (path == null) {
        _showMessage(
          'Unable to access the selected audio file.',
        );
        return;
      }

      preparedImport = await _externalImportService.importFile(
        sourcePath: path,
        originalFileName: selectedFile.name,
      );

      if (!mounted) return;

      final importedAudio = preparedImport;

      // Imported audio is unassigned by default.
      // Its original acquisition date may be unknown.

      setState(() {
        _pendingImportedAudio = importedAudio;
        _filePath = importedAudio.localPath;
        _recordingName = importedAudio.originalFileName;

        _recordingStartedAt = null;
        _capturePregnancyId = null;
        _pendingSaveResult = null;

        _pendingAudioMetadata = importedAudio.metadata;
        _currentAudioMetadata = importedAudio.metadata;

        _recordingDuration = importedAudio.measuredDuration ?? Duration.zero;

        _hasUnsavedRecording = true;
      });

      // Ownership has transferred to the page.
      preparedImport = null;

      if (importedAudio.requiresReview) {
        _showMessage(
          'Audio imported. Technical inspection is limited. '
          'Review the file before saving.',
        );
      } else {
        _showMessage(
          'Audio imported successfully. '
          'Preview or save your recording.',
        );
      }
    } on AudioImportException catch (e) {
      if (mounted) {
        _showMessage(e.message);
      }
    } catch (e) {
      debugPrint(
        'External audio import failed: \${e.runtimeType}',
      );

      if (mounted) {
        _showMessage(
          'Unable to import the selected audio file.',
        );
      }
    } finally {
      if (preparedImport != null) {
        try {
          await _externalImportService.discardImport(
            preparedImport,
          );
        } catch (e) {
          debugPrint(
            'Import cleanup failed: \${e.runtimeType}',
          );
        }
      }

      if (mounted) {
        setState(() {
          _isPickingAudio = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Play audio
  // --------------------------------------------------

  Future<void> _playAudio() async {
    if (_filePath == null || _isRecording || _isPlaying || _isBusy) {
      return;
    }

    final path = _filePath!;

    setState(() {
      _isLoadingAudio = true;
    });

    try {
      final audioFile = File(path);

      if (!await audioFile.exists() || await audioFile.length() == 0) {
        _showMessage(
          'This audio file is missing or empty.',
        );

        return;
      }

      await _player.stop();

      final duration = await _player.setFilePath(path);

      if (!mounted) return;

      await _player.seek(Duration.zero);

      if (!mounted) return;

      setState(() {
        _isPlaying = true;
        _isLoadingAudio = false;

        if (duration != null && !_hasMeasuredDuration) {
          _recordingDuration = duration;
        }
      });

      await _player.play();
    } catch (e) {
      debugPrint(
        'Audio playback failed: ${e.runtimeType}',
      );

      _timer?.cancel();

      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }

      _showMessage(
        'Unable to play this audio file. '
        'Please try another recording.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAudio = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Stop audio playback
  // --------------------------------------------------

  Future<void> _stopAudio() async {
    try {
      await _player.stop();

      _timer?.cancel();

      if (!mounted) return;

      setState(() {
        _isPlaying = false;
      });
    } catch (e) {
      debugPrint(
        'Stopping playback failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to stop audio playback.',
      );
    }
  }

  // --------------------------------------------------
  // Open My Memories library
  // --------------------------------------------------

  Future<void> _openSavedRecordings() async {
    if (_isBusy || _isRecording || _hasUnsavedRecording) {
      return;
    }

    setState(() {
      _isLoadingAudio = true;
    });

    try {
      await _player.stop();

      _timer?.cancel();

      if (!mounted) return;

      setState(() {
        _isPlaying = false;
        _isLoadingAudio = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const SavedRecordingsPage(),
        ),
      );

      if (!mounted) return;

      // Clear the previous selection because a
      // recording may have been renamed or deleted
      // while the library was open.

      setState(() {
        _filePath = null;
        _recordingName = null;
        _currentAudioMetadata = null;
        _recordingDuration = Duration.zero;
      });
    } catch (e) {
      debugPrint(
        'Opening My Memories failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to open My Memories.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingAudio = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Clean up resources
  // --------------------------------------------------

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _amplitudeSession++;
    _liveAmplitudeBuffer.clear();

    _timer?.cancel();

    _recordingStopwatch.stop();

    _playerSubscription?.cancel();
    _recorderSubscription?.cancel();

    _recorder.dispose();
    _player.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // Main user interface
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: !_isRecording && !_isBusy && !_hasUnsavedRecording,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _showMessage(
            'Please finish or discard your recording '
            'before leaving this page.',
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Audio Memories'),
          actions: [
            IconButton(
              tooltip: 'My Memories',
              onPressed: _isBusy || _isRecording || _hasUnsavedRecording
                  ? null
                  : _openSavedRecordings,
              icon: const Icon(
                Icons.folder_open_outlined,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Capture a little moment',
                style: theme.textTheme.headlineMedium,
              ),

              const SizedBox(height: 8),

              Text(
                'Record and save special audio memories '
                'throughout your pregnancy journey.',
                style: theme.textTheme.bodyLarge,
              ),

              const SizedBox(height: 24),

              // Audio visualization

              _buildVisualizationCard(context),

              const SizedBox(height: 20),

              // Recording quality selection

              AudioCaptureModeSelector(
                selectedMode: _selectedCaptureMode,
                enabled: !_isBusy &&
                    !_isRecording &&
                    !_isPlaying &&
                    !_hasUnsavedRecording,
                onChanged: (mode) {
                  if (_isBusy ||
                      _isRecording ||
                      _isPlaying ||
                      _hasUnsavedRecording) {
                    return;
                  }

                  setState(() {
                    _selectedCaptureMode = mode;
                  });
                },
              ),

              const SizedBox(height: 20),

              // Recording controls

              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: _isBusy ||
                          _isPlaying ||
                          _hasUnsavedRecording ||
                          (!_isRecording && !_isAppForeground)
                      ? null
                      : (_isRecording ? _stopRecording : _startRecording),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        _isRecording ? colors.error : colors.primary,
                    foregroundColor:
                        _isRecording ? colors.onError : colors.onPrimary,
                  ),
                  icon: Icon(
                    _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  ),
                  label: Text(
                    _isStartingRecording
                        ? 'Starting recording...'
                        : _isStoppingRecording
                            ? 'Finishing recording...'
                            : _isRecording
                                ? 'Stop recording'
                                : 'Record audio',
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Import audio

              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _isBusy ||
                          _isRecording ||
                          _isPlaying ||
                          _hasUnsavedRecording
                      ? null
                      : _pickAudioFile,
                  icon: const Icon(
                    Icons.upload_file_outlined,
                  ),
                  label: Text(
                    _isPickingAudio ? 'Importing audio...' : 'Import audio',
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Current recording

              if (_filePath != null && !_isRecording) ...[
                _buildCurrentRecordingCard(context),
                if (_currentAudioMetadata != null) ...[
                  const SizedBox(height: 12),
                  AudioMetadataPanel(
                    key: ValueKey(_filePath),
                    metadata: _currentAudioMetadata!,
                  ),
                ],
              ],

              // Advanced experimental audio analysis

              if (_filePath != null &&
                  !_isRecording &&
                  !_isStartingRecording &&
                  !_isStoppingRecording &&
                  !_isPickingAudio) ...[
                const SizedBox(height: 12),
                AdvancedAudioAnalysisPanel(
                  key: ValueKey(
                    'advanced-analysis-${_filePath!}',
                  ),
                  filePath: _filePath!,
                ),
              ],

              // Unsaved recording recovery

              if (_hasUnsavedRecording && !_isRecording) ...[
                const SizedBox(height: 12),
                Card(
                  color: colors.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unsaved recording',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Save or discard this recording '
                          'before starting a new one.',
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _isBusy || _isPlaying
                                ? null
                                : _retrySaveRecording,
                            icon: const Icon(
                              Icons.save_outlined,
                            ),
                            label: const Text(
                              'Save recording',
                            ),
                          ),
                        ),
                        Center(
                          child: TextButton.icon(
                            onPressed: _isBusy || _isPlaying
                                ? null
                                : _confirmDiscardRecording,
                            style: TextButton.styleFrom(
                              foregroundColor: colors.error,
                            ),
                            icon: const Icon(
                              Icons.delete_outline,
                            ),
                            label: const Text(
                              'Discard recording',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // My Memories library

              Card(
                color: colors.primaryContainer,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(
                    Icons.folder_special_outlined,
                    color: colors.onPrimaryContainer,
                    size: 30,
                  ),
                  title: Text(
                    'My Memories',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  subtitle: Text(
                    'View and manage your saved recordings.',
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: colors.onPrimaryContainer,
                  ),
                  onTap: _isBusy || _isRecording || _hasUnsavedRecording
                      ? null
                      : _openSavedRecordings,
                ),
              ),

              const SizedBox(height: 16),

              // Privacy information

              Card(
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your personal memories',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Recordings you save are '
                              'stored locally by SoundScope. '
                              'This feature does not '
                              'automatically submit them '
                              'to a research study.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Medical disclaimer

              Text(
                'Audio recordings are intended for '
                'personal memories and are not a '
                'substitute for medical monitoring.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // Visualization card
  // --------------------------------------------------

  Widget _buildVisualizationCard(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final waveformColor = _isRecording ? colors.error : colors.primary;

    final status = _isRecording
        ? 'Recording in progress'
        : _isPlaying
            ? 'Playing recording'
            : _isPickingAudio
                ? 'Importing audio...'
                : _isLoadingAudio
                    ? 'Loading audio...'
                    : _pendingImportedAudio != null
                        ? 'Imported audio ready for review'
                        : _hasUnsavedRecording
                            ? 'Recording ready for review'
                            : _filePath != null
                                ? 'Audio ready for playback'
                                : 'Ready to record';

    final duration =
        _isRecording ? _recordingStopwatch.elapsed : _recordingDuration;

    final filePath = _filePath;

    final canDisplayWaveform = filePath != null &&
        !_isRecording &&
        !_isStartingRecording &&
        !_isStoppingRecording;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              _isRecording ? Icons.mic : Icons.graphic_eq,
              color: waveformColor,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              status,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _formatDuration(duration),
              style: theme.textTheme.headlineLarge?.copyWith(
                color: waveformColor,
              ),
            ),
            const SizedBox(height: 20),
            if (_canMonitorAmplitude)
              LiveAmplitudeWidget(
                readings: _liveAmplitudeBuffer.readings,
                minimumDb: _liveAmplitudeBuffer.minimumDb,
                monitoringUnavailable: _amplitudeUnavailable,
              )
            else if (canDisplayWaveform)
              AudioWaveformPreview(
                key: ValueKey(filePath),
                filePath: filePath,
              )
            else
              SizedBox(
                height: 150,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isRecording ? Icons.mic : Icons.multitrack_audio,
                        size: 48,
                        color: waveformColor,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isRecording
                            ? 'Capturing original audio'
                            : _isStoppingRecording
                                ? 'Finalizing recording...'
                                : _isPickingAudio
                                    ? 'Preparing imported audio...'
                                    : _isStartingRecording
                                        ? 'Preparing recorder...'
                                        : 'No audio signal selected',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isRecording
                            ? 'Measured waveform available after recording.'
                            : 'Record or import audio to view its waveform.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // Current recording card
  // --------------------------------------------------

  Widget _buildCurrentRecordingCard(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current recording',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.audio_file_outlined,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _recordingName ??
                            (_hasUnsavedRecording
                                ? 'Unsaved recording'
                                : _filePath!.split('/').last),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _recordingDuration == Duration.zero &&
                                !_hasMeasuredDuration
                            ? 'Duration: Unknown'
                            : '${_hasMeasuredDuration ? 'Measured duration' : 'Estimated duration'}: '
                                '${_formatDuration(_recordingDuration)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isBusy || _isPlaying || _isRecording
                        ? null
                        : _playAudio,
                    icon: const Icon(
                      Icons.play_arrow_rounded,
                    ),
                    label: const Text('Play'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isPlaying ? _stopAudio : null,
                    icon: const Icon(
                      Icons.stop_rounded,
                    ),
                    label: const Text('Stop'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
