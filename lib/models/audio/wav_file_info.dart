/// Technical information extracted from a supported
/// RIFF/WAVE audio file.
///
/// This model currently supports integer PCM audio.
class WavFileInfo {
  final int audioFormatCode;
  final int sampleRate;
  final int numChannels;
  final int bitsPerSample;
  final int byteRate;
  final int blockAlign;
  final int dataOffset;
  final int dataSizeBytes;
  final int fileSizeBytes;

  WavFileInfo({
    required this.audioFormatCode,
    required this.sampleRate,
    required this.numChannels,
    required this.bitsPerSample,
    required this.byteRate,
    required this.blockAlign,
    required this.dataOffset,
    required this.dataSizeBytes,
    required this.fileSizeBytes,
  }) {
    if (audioFormatCode != 1) {
      throw ArgumentError(
        'Only integer PCM audio is currently supported.',
      );
    }

    if (sampleRate <= 0) {
      throw ArgumentError(
        'Sample rate must be positive.',
      );
    }

    if (numChannels <= 0) {
      throw ArgumentError(
        'Channel count must be positive.',
      );
    }

    if (![8, 16, 24, 32].contains(bitsPerSample)) {
      throw ArgumentError(
        'Unsupported PCM bit depth.',
      );
    }

    final expectedBlockAlign = numChannels * (bitsPerSample ~/ 8);

    if (blockAlign != expectedBlockAlign) {
      throw ArgumentError(
        'Invalid PCM block alignment.',
      );
    }

    if (byteRate != sampleRate * blockAlign) {
      throw ArgumentError(
        'Invalid PCM byte rate.',
      );
    }

    if (fileSizeBytes < 44) {
      throw ArgumentError(
        'File is too small for a supported WAV file.',
      );
    }

    if (dataOffset < 44 || dataOffset.isOdd) {
      throw ArgumentError(
        'Invalid audio data offset.',
      );
    }

    if (dataSizeBytes < 0) {
      throw ArgumentError(
        'Audio data size cannot be negative.',
      );
    }

    if (dataSizeBytes % blockAlign != 0) {
      throw ArgumentError(
        'Audio data contains incomplete sample frames.',
      );
    }

    if (dataOffset + dataSizeBytes > fileSizeBytes) {
      throw ArgumentError(
        'Audio data exceeds the file boundary.',
      );
    }
  }

  bool get isPcm => audioFormatCode == 1;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  bool get hasAudioData => dataSizeBytes > 0;

  int get bytesPerSample => bitsPerSample ~/ 8;

  int get bytesPerFrame => blockAlign;

  int get bitRate => byteRate * 8;

  int get sampleFrameCount => dataSizeBytes ~/ blockAlign;

  int get totalSampleCount => sampleFrameCount * numChannels;

  double get durationSeconds => sampleFrameCount / sampleRate;

  Duration get duration => Duration(
        microseconds:
            (durationSeconds * Duration.microsecondsPerSecond).round(),
      );

  double get nyquistFrequency => sampleRate / 2;

  int get dataEndOffset => dataOffset + dataSizeBytes;

  double get fileSizeMegabytes => fileSizeBytes / 1000000;

  double get audioDataMegabytes => dataSizeBytes / 1000000;

  String get codec {
    switch (bitsPerSample) {
      case 8:
        return 'pcm_u8';
      case 16:
        return 'pcm_s16le';
      case 24:
        return 'pcm_s24le';
      case 32:
        return 'pcm_s32le';
      default:
        throw StateError(
          'Unsupported PCM bit depth.',
        );
    }
  }
}
