import 'spectral_processing_status.dart';
import 'spectrogram_data.dart';

class SpectralProcessingState {
  final SpectralProcessingStatus status;
  final SpectrogramData? data;
  final String? message;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  const SpectralProcessingState({
    this.status = SpectralProcessingStatus.idle,
    this.data,
    this.message,
    this.startedAt,
    this.finishedAt,
  });

  bool get isBusy => status.isBusy;

  bool get hasData =>
      status == SpectralProcessingStatus.completed && data != null;

  bool get hasError => status == SpectralProcessingStatus.failed;

  bool get wasCancelled => status == SpectralProcessingStatus.cancelled;

  Duration? get processingDuration {
    final start = startedAt;
    final finish = finishedAt;

    if (start == null || finish == null) {
      return null;
    }

    return finish.difference(start);
  }
}
