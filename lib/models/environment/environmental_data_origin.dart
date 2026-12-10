enum EnvironmentalDataOrigin {
  observed,
  estimated,
  derived,
  synthetic,
  unknown,
}

extension EnvironmentalDataOriginExtension on EnvironmentalDataOrigin {
  String get label {
    switch (this) {
      case EnvironmentalDataOrigin.observed:
        return 'Observed';
      case EnvironmentalDataOrigin.estimated:
        return 'Estimated';
      case EnvironmentalDataOrigin.derived:
        return 'Derived';
      case EnvironmentalDataOrigin.synthetic:
        return 'Synthetic';
      case EnvironmentalDataOrigin.unknown:
        return 'Unknown';
    }
  }

  bool get isObserved => this == EnvironmentalDataOrigin.observed;

  bool get isSynthetic => this == EnvironmentalDataOrigin.synthetic;

  bool get isDerived =>
      this == EnvironmentalDataOrigin.derived ||
      this == EnvironmentalDataOrigin.estimated;

  bool get requiresOriginReview => this == EnvironmentalDataOrigin.unknown;
}

class EnvironmentalDataOriginResolver {
  const EnvironmentalDataOriginResolver._();

  static EnvironmentalDataOrigin fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalDataOrigin.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final origin in EnvironmentalDataOrigin.values) {
      if (origin.name.toLowerCase() == normalized) {
        return origin;
      }
    }

    return EnvironmentalDataOrigin.unknown;
  }
}
