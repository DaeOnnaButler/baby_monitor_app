enum AudioWindowType {
  rectangular,
  hann,
  hamming,
  blackman,
}

extension AudioWindowTypeExtension on AudioWindowType {
  String get label {
    switch (this) {
      case AudioWindowType.rectangular:
        return 'Rectangular';
      case AudioWindowType.hann:
        return 'Hann';
      case AudioWindowType.hamming:
        return 'Hamming';
      case AudioWindowType.blackman:
        return 'Blackman';
    }
  }
}

enum AudioWindowConvention {
  symmetric,
  periodic,
}
