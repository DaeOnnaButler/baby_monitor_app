enum AudioFormat {
  wav,
  m4a,
  aac,
  mp3,
  flac,
  ogg,
  opus,
  caf,
  aiff,
  pcm,
  unknown,
}

extension AudioFormatExtension on AudioFormat {
  String get label => switch (this) {
        AudioFormat.wav => 'WAV',
        AudioFormat.m4a => 'M4A',
        AudioFormat.aac => 'AAC',
        AudioFormat.mp3 => 'MP3',
        AudioFormat.flac => 'FLAC',
        AudioFormat.ogg => 'OGG',
        AudioFormat.opus => 'Opus',
        AudioFormat.caf => 'CAF',
        AudioFormat.aiff => 'AIFF',
        AudioFormat.pcm => 'Raw PCM',
        AudioFormat.unknown => 'Unknown',
      };

  String? get fileExtension => switch (this) {
        AudioFormat.unknown => null,
        _ => name,
      };

  bool get isRawPcm => this == AudioFormat.pcm;

  bool get isWaveContainer => this == AudioFormat.wav;
}

class AudioFormatResolver {
  const AudioFormatResolver._();

  static AudioFormat fromExtension(String extension) {
    final normalized =
        extension.trim().toLowerCase().replaceFirst(RegExp(r'^\.'), '');

    return switch (normalized) {
      'wav' || 'wave' => AudioFormat.wav,
      'm4a' => AudioFormat.m4a,
      'aac' => AudioFormat.aac,
      'mp3' => AudioFormat.mp3,
      'flac' => AudioFormat.flac,
      'ogg' || 'oga' => AudioFormat.ogg,
      'opus' => AudioFormat.opus,
      'caf' => AudioFormat.caf,
      'aiff' || 'aif' || 'aifc' => AudioFormat.aiff,
      'pcm' => AudioFormat.pcm,
      _ => AudioFormat.unknown,
    };
  }

  static AudioFormat fromFileName(String fileName) {
    final baseName = fileName.replaceAll('\\', '/').split('/').last;

    final dotIndex = baseName.lastIndexOf('.');

    if (dotIndex <= 0 || dotIndex == baseName.length - 1) {
      return AudioFormat.unknown;
    }

    return fromExtension(
      baseName.substring(dotIndex + 1),
    );
  }
}
