enum AudioSource {
  microphone,
  externalImport,
  synthetic,
  unknown,
}

extension AudioSourceExtension on AudioSource {
  String get label => switch (this) {
        AudioSource.microphone => 'Device microphone',
        AudioSource.externalImport => 'External audio import',
        AudioSource.synthetic => 'Synthetic test audio',
        AudioSource.unknown => 'Unknown source',
      };

  bool get isImported => this == AudioSource.externalImport;

  bool get isSynthetic => this == AudioSource.synthetic;

  bool get isMicrophone => this == AudioSource.microphone;
}

class AudioSourceResolver {
  const AudioSourceResolver._();

  static AudioSource fromValue(String? value) {
    return switch (value) {
      'microphone' => AudioSource.microphone,
      'externalImport' => AudioSource.externalImport,
      'synthetic' => AudioSource.synthetic,
      _ => AudioSource.unknown,
    };
  }
}
