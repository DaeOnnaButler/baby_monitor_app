import 'dart:typed_data';

import 'spectrogram_config.dart';

/// Display-oriented time-frequency representation.
///
/// Values are stored in time-major order:
/// index = timeBin * frequencyBinCount + frequencyBin.
///
/// Values represent spectral amplitude in dBFS.
/// This is not a reversible complex spectrum.
class SpectrogramData {
  final int sampleRate;
  final int numChannels;
  final int channelIndex;
  final int totalSamples;
  final int originalStftFrameCount;
  final SpectrogramConfig config;

  final Float64List _timeEdges;
  final Float64List _frequencyEdges;
  final Float32List _values;

  SpectrogramData({
    required this.sampleRate,
    required this.numChannels,
    required this.channelIndex,
    required this.totalSamples,
    required this.originalStftFrameCount,
    required this.config,
    required List<double> timeEdges,
    required List<double> frequencyEdges,
    required Float32List values,
  })  : _timeEdges = Float64List.fromList(timeEdges),
        _frequencyEdges = Float64List.fromList(frequencyEdges),
        _values = Float32List.fromList(values) {
    if (sampleRate <= 0 ||
        numChannels <= 0 ||
        channelIndex < 0 ||
        channelIndex >= numChannels ||
        totalSamples <= 0 ||
        originalStftFrameCount <= 0) {
      throw ArgumentError(
        'Invalid spectrogram source information.',
      );
    }

    _validateEdges(_timeEdges, 'timeEdges');
    _validateEdges(
      _frequencyEdges,
      'frequencyEdges',
    );

    if (timeBinCount > config.maximumTimeBins ||
        frequencyBinCount > config.maximumFrequencyBins ||
        timeBinCount > originalStftFrameCount ||
        frequencyBinCount > config.stftConfig.frequencyBinCount) {
      throw ArgumentError(
        'Spectrogram dimensions exceed limits.',
      );
    }

    if (_values.length != timeBinCount * frequencyBinCount) {
      throw ArgumentError(
        'Spectrogram matrix size does not '
        'match its dimensions.',
      );
    }

    if (_values.any((value) => !value.isFinite)) {
      throw ArgumentError(
        'Spectrogram values must be finite.',
      );
    }

    const tolerance = 1e-9;

    if (_timeEdges.first < 0 || _timeEdges.last > durationSeconds + tolerance) {
      throw ArgumentError(
        'Time edges exceed recording duration.',
      );
    }

    if (_frequencyEdges.first < config.minimumFrequencyHz - tolerance ||
        _frequencyEdges.last >
            config.effectiveMaximumFrequency(
                  sampleRate,
                ) +
                tolerance) {
      throw ArgumentError(
        'Frequency edges exceed the configured range.',
      );
    }
  }

  int get timeBinCount => _timeEdges.length - 1;

  int get frequencyBinCount => _frequencyEdges.length - 1;

  int get cellCount => _values.length;

  double get durationSeconds => totalSamples / sampleRate;

  double get nyquistFrequency => sampleRate / 2.0;

  double get fftFrequencyResolution => config.stftConfig.frequencyResolution(
        sampleRate,
      );

  double get minimumFrequencyHz => _frequencyEdges.first;

  double get maximumFrequencyHz => _frequencyEdges.last;

  double get startTimeSeconds => _timeEdges.first;

  double get endTimeSeconds => _timeEdges.last;

  int get estimatedMatrixBytes => _values.lengthInBytes;

  int get estimatedArrayBytes =>
      _values.lengthInBytes +
      _timeEdges.lengthInBytes +
      _frequencyEdges.lengthInBytes;

  bool get isTimeAggregated => timeBinCount < originalStftFrameCount;

  Float32List get values => Float32List.fromList(_values);

  Float64List get timeEdges => Float64List.fromList(_timeEdges);

  Float64List get frequencyEdges => Float64List.fromList(_frequencyEdges);

  double dbAt({
    required int timeBin,
    required int frequencyBin,
  }) {
    _validateTimeBin(timeBin);
    _validateFrequencyBin(frequencyBin);

    return _values[timeBin * frequencyBinCount + frequencyBin];
  }

  double normalizedAt({
    required int timeBin,
    required int frequencyBin,
  }) {
    return config.normalizeDb(
      dbAt(
        timeBin: timeBin,
        frequencyBin: frequencyBin,
      ),
    );
  }

  double timeStartAt(int timeBin) {
    _validateTimeBin(timeBin);
    return _timeEdges[timeBin];
  }

  double timeEndAt(int timeBin) {
    _validateTimeBin(timeBin);
    return _timeEdges[timeBin + 1];
  }

  double timeCenterAt(int timeBin) {
    return (timeStartAt(timeBin) + timeEndAt(timeBin)) / 2;
  }

  double frequencyStartAt(int frequencyBin) {
    _validateFrequencyBin(frequencyBin);
    return _frequencyEdges[frequencyBin];
  }

  double frequencyEndAt(int frequencyBin) {
    _validateFrequencyBin(frequencyBin);
    return _frequencyEdges[frequencyBin + 1];
  }

  double frequencyCenterAt(int frequencyBin) {
    return (frequencyStartAt(frequencyBin) + frequencyEndAt(frequencyBin)) / 2;
  }

  void _validateEdges(
    List<double> edges,
    String name,
  ) {
    if (edges.length < 2) {
      throw ArgumentError(
        '$name requires at least two boundaries.',
      );
    }

    for (var i = 0; i < edges.length; i++) {
      if (!edges[i].isFinite || (i > 0 && edges[i] <= edges[i - 1])) {
        throw ArgumentError(
          '$name must be finite and '
          'strictly increasing.',
        );
      }
    }
  }

  void _validateTimeBin(int index) {
    if (index < 0 || index >= timeBinCount) {
      throw RangeError.range(
        index,
        0,
        timeBinCount - 1,
        'timeBin',
      );
    }
  }

  void _validateFrequencyBin(int index) {
    if (index < 0 || index >= frequencyBinCount) {
      throw RangeError.range(
        index,
        0,
        frequencyBinCount - 1,
        'frequencyBin',
      );
    }
  }
}
