import '../../models/audio/audio_format.dart';

class AudioFileNaming {
  AudioFileNaming._();

  /// Returns the recognized format suggested by a filename.
  ///
  /// This does not inspect the actual file contents and
  /// must not be treated as verified audio format detection.
  static AudioFormat formatFromPath(String sourcePath) {
    return AudioFormatResolver.fromFileName(sourcePath);
  }

  /// Returns a safe extension for persistent storage.
  ///
  /// Unknown or missing extensions use a generic binary
  /// extension instead of incorrectly identifying the file.
  static String storageExtension(String sourcePath) {
    final format = formatFromPath(sourcePath);

    return format.fileExtension ?? 'bin';
  }

  /// Generates a safe storage filename using an internal ID.
  ///
  /// The original filename is not used as the storage path.
  static String buildStorageFileName({
    required String recordingId,
    required String sourcePath,
  }) {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(recordingId)) {
      throw ArgumentError.value(
        recordingId,
        'recordingId',
        'Recording ID contains invalid characters.',
      );
    }

    final extension = storageExtension(sourcePath);

    return '$recordingId.$extension';
  }
}
