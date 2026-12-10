import 'package:flutter/foundation.dart';

import '../../models/audio/spectral_processing_state.dart';
import '../../models/audio/spectral_processing_status.dart';
import '../../models/audio/spectrogram_config.dart';
import '../../services/audio/spectral_processing_service.dart';

class SpectralProcessingController extends ChangeNotifier {
  final SpectralProcessingService service;

  SpectralProcessingController({
    this.service = const SpectralProcessingService(),
  });

  SpectralProcessingState _state = const SpectralProcessingState();

  SpectralProcessingJob? _activeJob;

  int _requestId = 0;
  bool _disposed = false;

  SpectralProcessingState get state => _state;

  bool get isBusy => _state.isBusy;

  bool get hasData => _state.hasData;

  void _updateState(
    SpectralProcessingState state,
  ) {
    if (_disposed) return;

    _state = state;
    notifyListeners();
  }

  Future<void> analyze({
    required String filePath,
    SpectrogramConfig? config,
    int channelIndex = 0,
  }) async {
    if (_disposed) {
      throw StateError(
        'Processing controller has been disposed.',
      );
    }

    final requestId = ++_requestId;

    _activeJob?.cancel();
    _activeJob = null;

    final startedAt = DateTime.now().toUtc();

    _updateState(
      SpectralProcessingState(
        status: SpectralProcessingStatus.preparing,
        startedAt: startedAt,
      ),
    );

    if (_disposed || requestId != _requestId) {
      return;
    }

    try {
      final job = service.start(
        filePath: filePath,
        config: config,
        channelIndex: channelIndex,
      );

      _activeJob = job;

      // Attach the result handler before notifying
      // listeners that processing has started.
      final resultFuture = job.result.then(
        (data) {
          if (_disposed || requestId != _requestId) {
            return;
          }

          _activeJob = null;

          _updateState(
            SpectralProcessingState(
              status: SpectralProcessingStatus.completed,
              data: data,
              startedAt: startedAt,
              finishedAt: DateTime.now().toUtc(),
            ),
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_disposed || requestId != _requestId) {
            return;
          }

          _activeJob = null;

          final cancelled = error is SpectralProcessingCancelledException;

          _updateState(
            SpectralProcessingState(
              status: cancelled
                  ? SpectralProcessingStatus.cancelled
                  : SpectralProcessingStatus.failed,
              message: cancelled
                  ? 'Audio analysis was cancelled.'
                  : 'Unable to generate a spectrogram.',
              startedAt: startedAt,
              finishedAt: DateTime.now().toUtc(),
            ),
          );

          if (!cancelled) {
            debugPrint(
              'Spectral processing error: '
              '${error.runtimeType}',
            );
          }
        },
      );

      _updateState(
        SpectralProcessingState(
          status: SpectralProcessingStatus.processing,
          startedAt: startedAt,
        ),
      );

      await resultFuture;
    } catch (error) {
      if (_disposed || requestId != _requestId) {
        return;
      }

      _activeJob = null;

      _updateState(
        SpectralProcessingState(
          status: SpectralProcessingStatus.failed,
          message: 'Unable to start audio analysis.',
          startedAt: startedAt,
          finishedAt: DateTime.now().toUtc(),
        ),
      );

      debugPrint(
        'Spectral processing startup error: '
        '${error.runtimeType}',
      );
    }
  }

  void cancel() {
    if (_disposed || !_state.isBusy) return;

    ++_requestId;

    _activeJob?.cancel();
    _activeJob = null;

    _updateState(
      SpectralProcessingState(
        status: SpectralProcessingStatus.cancelled,
        message: 'Audio analysis was cancelled.',
        startedAt: _state.startedAt,
        finishedAt: DateTime.now().toUtc(),
      ),
    );
  }

  void reset() {
    if (_disposed) return;

    ++_requestId;

    _activeJob?.cancel();
    _activeJob = null;

    _updateState(
      const SpectralProcessingState(),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    ++_requestId;

    _activeJob?.cancel();
    _activeJob = null;

    super.dispose();
  }
}
