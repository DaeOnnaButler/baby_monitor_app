enum SpectralProcessingStatus {
  idle,
  preparing,
  processing,
  completed,
  cancelled,
  failed,
}

extension SpectralProcessingStatusExtension on SpectralProcessingStatus {
  String get label {
    switch (this) {
      case SpectralProcessingStatus.idle:
        return 'Ready for analysis';

      case SpectralProcessingStatus.preparing:
        return 'Preparing audio analysis';

      case SpectralProcessingStatus.processing:
        return 'Generating spectrogram';

      case SpectralProcessingStatus.completed:
        return 'Analysis complete';

      case SpectralProcessingStatus.cancelled:
        return 'Analysis cancelled';

      case SpectralProcessingStatus.failed:
        return 'Analysis unavailable';
    }
  }

  bool get isBusy =>
      this == SpectralProcessingStatus.preparing ||
      this == SpectralProcessingStatus.processing;

  bool get isTerminal =>
      this == SpectralProcessingStatus.completed ||
      this == SpectralProcessingStatus.cancelled ||
      this == SpectralProcessingStatus.failed;
}
