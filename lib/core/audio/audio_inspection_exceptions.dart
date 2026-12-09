/// Indicates that the audio container or encoding
/// is not currently supported by SoundScope.
///
/// Does not imply that the original file is corrupted.
class UnsupportedAudioFormatException extends FormatException {
  const UnsupportedAudioFormatException(super.message);
}

/// Indicates that a recognized audio structure
/// failed technical validation.
///
/// Does not imply that the original file changed
/// after acquisition.
class InvalidAudioStructureException extends FormatException {
  const InvalidAudioStructureException(super.message);
}
