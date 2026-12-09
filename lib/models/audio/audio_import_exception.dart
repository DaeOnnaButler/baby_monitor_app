enum AudioImportFailure {
  emptyFile,
  fileTooLarge,
  temporaryStorageLimit,
  sourceUnavailable,
  integrityMismatch,
  invalidAudio,
}

class AudioImportException implements Exception {
  final AudioImportFailure reason;
  final String message;

  const AudioImportException({
    required this.reason,
    required this.message,
  });

  @override
  String toString() => message;
}
