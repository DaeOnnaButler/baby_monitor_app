enum DigitalFilterType {
  lowPass,
  highPass,
  bandPass,
  notch,
}

extension DigitalFilterTypeExtension on DigitalFilterType {
  String get label {
    switch (this) {
      case DigitalFilterType.lowPass:
        return 'Low-pass';

      case DigitalFilterType.highPass:
        return 'High-pass';

      case DigitalFilterType.bandPass:
        return 'Band-pass';

      case DigitalFilterType.notch:
        return 'Notch';
    }
  }

  String get description {
    switch (this) {
      case DigitalFilterType.lowPass:
        return 'Attenuates frequencies above '
            'the cutoff frequency.';

      case DigitalFilterType.highPass:
        return 'Attenuates frequencies below '
            'the cutoff frequency.';

      case DigitalFilterType.bandPass:
        return 'Preserves a selected frequency '
            'range while attenuating frequencies '
            'outside that range.';

      case DigitalFilterType.notch:
        return 'Attenuates a narrow frequency '
            'range around a center frequency.';
    }
  }

  bool get requiresFrequencyRange => this == DigitalFilterType.bandPass;

  bool get requiresSingleFrequency => !requiresFrequencyRange;

  bool get usesCenterFrequency => this == DigitalFilterType.notch;
}

class DigitalFilterTypeResolver {
  const DigitalFilterTypeResolver._();

  static DigitalFilterType fromValue(String value) {
    for (final type in DigitalFilterType.values) {
      if (type.name == value) {
        return type;
      }
    }

    throw ArgumentError.value(
      value,
      'value',
      'Unsupported digital filter type.',
    );
  }
}
