import 'package:just_audio/just_audio.dart';

import 'audio_player_interface.dart';

class NativeAudioPlayer implements AudioPlayerInterface {
  NativeAudioPlayer({
    AudioPlayer? player,
  }) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  @override
  Future<Duration?> setFilePath(String path) {
    return _player.setFilePath(path);
  }

  @override
  Future<void> seek(Duration position) {
    return _player.seek(position);
  }

  @override
  Future<void> play() {
    return _player.play();
  }

  @override
  Future<void> stop() {
    return _player.stop();
  }

  @override
  Future<void> dispose() {
    return _player.dispose();
  }
}
