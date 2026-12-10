/// Identifies the provider responsible for the
/// original environmental data.
enum EnvironmentalProviderType {
  ellona,
  beiwe,
  soundScope,
  simulated,
  thirdParty,
  manual,
  unknown,
}

extension EnvironmentalProviderTypeExtension on EnvironmentalProviderType {
  String get label {
    switch (this) {
      case EnvironmentalProviderType.ellona:
        return 'Ellona';
      case EnvironmentalProviderType.beiwe:
        return 'Beiwe';
      case EnvironmentalProviderType.soundScope:
        return 'SoundScope';
      case EnvironmentalProviderType.simulated:
        return 'Simulated provider';
      case EnvironmentalProviderType.thirdParty:
        return 'Third-party provider';
      case EnvironmentalProviderType.manual:
        return 'Manual entry';
      case EnvironmentalProviderType.unknown:
        return 'Unknown provider';
    }
  }

  bool get isSimulated => this == EnvironmentalProviderType.simulated;

  bool get isExternal =>
      this == EnvironmentalProviderType.ellona ||
      this == EnvironmentalProviderType.beiwe ||
      this == EnvironmentalProviderType.thirdParty;

  bool get isKnown => this != EnvironmentalProviderType.unknown;
}

class EnvironmentalProviderTypeResolver {
  const EnvironmentalProviderTypeResolver._();

  static EnvironmentalProviderType fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalProviderType.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final provider in EnvironmentalProviderType.values) {
      if (provider.name.toLowerCase() == normalized) {
        return provider;
      }
    }

    return EnvironmentalProviderType.unknown;
  }
}
