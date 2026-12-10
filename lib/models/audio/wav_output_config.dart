enum WavAmplitudePolicy {
  reject,
  clip,
}

class WavOutputConfig {
  static const int schemaVersion = 1;

  final int bitsPerSample;

  final WavAmplitudePolicy amplitudePolicy;

  WavOutputConfig({
    this.bitsPerSample = 24,
    this.amplitudePolicy = WavAmplitudePolicy.reject,
  }) {
    if (![16, 24, 32].contains(bitsPerSample)) {
      throw ArgumentError.value(
        bitsPerSample,
        'bitsPerSample',
        'Supported output depths are 16, 24 and 32.',
      );
    }
  }

  int get bytesPerSample => bitsPerSample ~/ 8;

  bool get allowsClipping => amplitudePolicy == WavAmplitudePolicy.clip;

  int get minimumIntegerValue => -(1 << (bitsPerSample - 1));

  int get maximumIntegerValue => (1 << (bitsPerSample - 1)) - 1;

  int blockAlign(int numChannels) {
    if (numChannels <= 0) {
      throw ArgumentError.value(
        numChannels,
        'numChannels',
      );
    }

    return numChannels * bytesPerSample;
  }

  int byteRate({
    required int sampleRate,
    required int numChannels,
  }) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(
        sampleRate,
        'sampleRate',
      );
    }

    return sampleRate * blockAlign(numChannels);
  }

  int estimateDataSize({
    required int frameCount,
    required int numChannels,
  }) {
    if (frameCount < 0) {
      throw ArgumentError.value(
        frameCount,
        'frameCount',
      );
    }

    return frameCount * blockAlign(numChannels);
  }

  int estimateFileSize({
    required int frameCount,
    required int numChannels,
  }) {
    final dataSize = estimateDataSize(
      frameCount: frameCount,
      numChannels: numChannels,
    );

    return 44 + dataSize + (dataSize.isOdd ? 1 : 0);
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'bitsPerSample': bitsPerSample,
      'amplitudePolicy': amplitudePolicy.name,
    };
  }

  factory WavOutputConfig.fromJson(
    Map<String, Object?> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw const FormatException(
        'Unsupported WAV output configuration schema.',
      );
    }

    final policyName = json['amplitudePolicy'];

    final policy = WavAmplitudePolicy.values.firstWhere(
      (value) => value.name == policyName,
      orElse: () => throw const FormatException(
        'Unsupported WAV amplitude policy.',
      ),
    );

    return WavOutputConfig(
      bitsPerSample: json['bitsPerSample'] as int,
      amplitudePolicy: policy,
    );
  }
}
