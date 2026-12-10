import 'dart:async';
import 'dart:isolate';

import '../../models/audio/spectrogram_config.dart';
import '../../models/audio/spectrogram_data.dart';
import 'spectrogram_generation_service.dart';

class SpectralProcessingCancelledException implements Exception {
  const SpectralProcessingCancelledException();

  @override
  String toString() => 'Spectral processing cancelled.';
}

class SpectralProcessingException implements Exception {
  final String message;

  const SpectralProcessingException(this.message);

  @override
  String toString() => message;
}

class _SpectralWorkerRequest {
  final SendPort sendPort;
  final String filePath;
  final SpectrogramConfig config;
  final int channelIndex;

  const _SpectralWorkerRequest({
    required this.sendPort,
    required this.filePath,
    required this.config,
    required this.channelIndex,
  });
}

Future<void> _spectralWorker(
  _SpectralWorkerRequest request,
) async {
  try {
    const service = SpectrogramGenerationService();

    final result = await service.generateSpectrogram(
      request.filePath,
      config: request.config,
      channelIndex: request.channelIndex,
    );

    Isolate.exit(
      request.sendPort,
      result,
    );
  } catch (error) {
    Isolate.exit(
      request.sendPort,
      SpectralProcessingException(error.toString()),
    );
  }
}

class SpectralProcessingJob {
  final Completer<SpectrogramData> _completer = Completer<SpectrogramData>();

  final ReceivePort _receivePort = ReceivePort();

  Isolate? _isolate;
  StreamSubscription<dynamic>? _subscription;

  bool _finished = false;
  bool _cancelled = false;

  Future<SpectrogramData> get result => _completer.future;

  bool get isFinished => _finished;

  bool get isCancelled => _cancelled;

  SpectralProcessingJob._({
    required String filePath,
    required SpectrogramConfig config,
    required int channelIndex,
  }) {
    _subscription = _receivePort.listen(
      _handleMessage,
    );

    unawaited(
      _start(
        filePath: filePath,
        config: config,
        channelIndex: channelIndex,
      ),
    );
  }

  Future<void> _start({
    required String filePath,
    required SpectrogramConfig config,
    required int channelIndex,
  }) async {
    try {
      final isolate = await Isolate.spawn(
        _spectralWorker,
        _SpectralWorkerRequest(
          sendPort: _receivePort.sendPort,
          filePath: filePath,
          config: config,
          channelIndex: channelIndex,
        ),
        onError: _receivePort.sendPort,
        onExit: _receivePort.sendPort,
        errorsAreFatal: true,
        debugName: 'soundscope-spectral-worker',
      );

      if (_finished) {
        isolate.kill(
          priority: Isolate.immediate,
        );
        return;
      }

      _isolate = isolate;
    } catch (error, stackTrace) {
      _completeError(error, stackTrace);
    }
  }

  void _handleMessage(dynamic message) {
    if (_finished) return;

    if (message is SpectrogramData) {
      _finished = true;
      _completer.complete(message);
      _cleanup();
      return;
    }

    if (message is SpectralProcessingException) {
      _completeError(message);
      return;
    }

    if (message is List && message.isNotEmpty) {
      _completeError(
        SpectralProcessingException(
          message.first.toString(),
        ),
      );
      return;
    }

    if (message == null) {
      _completeError(
        const SpectralProcessingException(
          'Analysis worker exited without a result.',
        ),
      );
      return;
    }

    _completeError(
      const SpectralProcessingException(
        'Unexpected analysis worker response.',
      ),
    );
  }

  void _completeError(
    Object error, [
    StackTrace? stackTrace,
  ]) {
    if (_finished) return;

    _finished = true;

    _completer.completeError(
      error,
      stackTrace,
    );

    _cleanup();
  }

  void cancel() {
    if (_finished) return;

    _cancelled = true;

    _completeError(
      const SpectralProcessingCancelledException(),
    );
  }

  void _cleanup() {
    _isolate?.kill(
      priority: Isolate.immediate,
    );

    _isolate = null;

    final subscription = _subscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    _subscription = null;

    _receivePort.close();
  }
}

class SpectralProcessingService {
  const SpectralProcessingService();

  SpectralProcessingJob start({
    required String filePath,
    SpectrogramConfig? config,
    int channelIndex = 0,
  }) {
    if (filePath.trim().isEmpty) {
      throw ArgumentError.value(
        filePath,
        'filePath',
      );
    }

    if (channelIndex < 0) {
      throw ArgumentError.value(
        channelIndex,
        'channelIndex',
      );
    }

    return SpectralProcessingJob._(
      filePath: filePath,
      config: config ?? SpectrogramConfig(),
      channelIndex: channelIndex,
    );
  }
}
