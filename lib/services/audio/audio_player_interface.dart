import 'package:just_audio/just_audio.dart';

abstract interface class AudioPlayerInterface {
  Stream<PlayerState> get playerStateStream;

  Future<Duration?> setFilePath(String path);

  Future<void> seek(Duration position);

  Future<void> play();

  Future<void> stop();

  Future<void> dispose();
}
