/// Configurable storage limits for external audio acquisition.
class AudioImportPolicy {
  final int maximumFileSizeBytes;
  final int maximumTemporaryStorageBytes;
  final Duration temporaryRetention;

  const AudioImportPolicy({
    this.maximumFileSizeBytes = 500000000,
    this.maximumTemporaryStorageBytes = 1000000000,
    this.temporaryRetention = const Duration(hours: 24),
  })  : assert(maximumFileSizeBytes > 0),
        assert(maximumTemporaryStorageBytes >= maximumFileSizeBytes);

  static const standard = AudioImportPolicy();

  double get maximumFileSizeMb => maximumFileSizeBytes / 1000000;

  double get maximumTemporaryStorageMb =>
      maximumTemporaryStorageBytes / 1000000;

  void validate() {
    if (maximumFileSizeBytes <= 0) {
      throw ArgumentError(
        'Maximum file size must be positive.',
      );
    }

    if (maximumTemporaryStorageBytes < maximumFileSizeBytes) {
      throw ArgumentError(
        'Temporary storage limit cannot be smaller '
        'than the individual file size limit.',
      );
    }

    if (temporaryRetention <= Duration.zero) {
      throw ArgumentError(
        'Temporary retention must be positive.',
      );
    }
  }

  bool allowsFileSize(int bytes) {
    validate();

    return bytes > 0 && bytes <= maximumFileSizeBytes;
  }

  bool allowsAdditionalStorage({
    required int existingBytes,
    required int incomingBytes,
  }) {
    validate();

    if (existingBytes < 0 || !allowsFileSize(incomingBytes)) {
      return false;
    }

    return existingBytes + incomingBytes <= maximumTemporaryStorageBytes;
  }

  bool isExpired({
    required DateTime createdAt,
    required DateTime now,
  }) {
    validate();

    return now.difference(createdAt) >= temporaryRetention;
  }
}
