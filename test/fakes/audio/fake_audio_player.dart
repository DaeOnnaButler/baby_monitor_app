import 'dart:async';

import 'package:just_audio/just_audio.dart';

import 'package:fetal_monitoring_app_new/services/audio/audio_player_interface.dart';

class FakeAudioPlayer implements AudioPlayerInterface {
  final StreamController<PlayerState> _states =
      StreamController<PlayerState>.broadcast();

  bool playing = false;
  bool disposed = false;

  bool failOnLoad = false;
  bool failOnPlay = false;
  bool failOnStop = false;

  Duration? audioDuration = const Duration(seconds: 1);

  Duration position = Duration.zero;

  String? loadedPath;

  int loadCalls = 0;
  int playCalls = 0;
  int stopCalls = 0;
  int seekCalls = 0;
  int disposeCalls = 0;

  Completer<void>? _playbackCompletion;

  @override
  Stream<PlayerState> get playerStateStream => _states.stream;

  void _emit(ProcessingState state) {
    if (!disposed) {
      _states.add(
        PlayerState(playing, state),
      );
    }
  }

  @override
  Future<Duration?> setFilePath(String path) async {
    loadCalls++;

    if (failOnLoad) {
      throw StateError('Simulated audio loading failure');
    }

    loadedPath = path;
    position = Duration.zero;

    _emit(ProcessingState.ready);

    return audioDuration;
  }

  @override
  Future<void> seek(Duration newPosition) async {
    seekCalls++;
    position = newPosition;
  }

  @override
  Future<void> play() async {
    playCalls++;

    if (failOnPlay) {
      throw StateError('Simulated playback failure');
    }

    if (playing) return;

    playing = true;

    final completion = Completer<void>();

    _playbackCompletion = completion;

    _emit(ProcessingState.ready);

    await completion.future;
  }

  void _completePlaybackFuture() {
    final completion = _playbackCompletion;

    if (completion != null && !completion.isCompleted) {
      completion.complete();
    }

    _playbackCompletion = null;
  }

  void simulatePlaybackCompleted() {
    if (disposed) return;

    playing = false;

    position = audioDuration ?? position;

    _emit(ProcessingState.completed);

    _completePlaybackFuture();
  }

  @override
  Future<void> stop() async {
    stopCalls++;

    if (failOnStop) {
      throw StateError('Simulated playback stop failure');
    }

    playing = false;

    _emit(ProcessingState.idle);

    _completePlaybackFuture();
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;

    if (disposed) return;

    playing = false;
    disposed = true;

    _completePlaybackFuture();

    await _states.close();
  }
}
