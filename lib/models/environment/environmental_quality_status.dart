/// Overall quality assessment of an environmental
/// measurement.
///
/// A valid measurement is not necessarily calibrated
/// or scientifically validated for a particular study.
enum EnvironmentalQualityStatus {
  valid,
  estimated,
  suspect,
  invalid,
  missing,
  unknown,
}

extension EnvironmentalQualityStatusExtension on EnvironmentalQualityStatus {
  String get label {
    switch (this) {
      case EnvironmentalQualityStatus.valid:
        return 'Valid';
      case EnvironmentalQualityStatus.estimated:
        return 'Estimated';
      case EnvironmentalQualityStatus.suspect:
        return 'Suspect';
      case EnvironmentalQualityStatus.invalid:
        return 'Invalid';
      case EnvironmentalQualityStatus.missing:
        return 'Missing';
      case EnvironmentalQualityStatus.unknown:
        return 'Unknown';
    }
  }

  String get description {
    switch (this) {
      case EnvironmentalQualityStatus.valid:
        return 'Passed applicable validation checks.';
      case EnvironmentalQualityStatus.estimated:
        return 'Calculated or inferred measurement.';
      case EnvironmentalQualityStatus.suspect:
        return 'Potential measurement reliability concerns.';
      case EnvironmentalQualityStatus.invalid:
        return 'Failed applicable validation checks.';
      case EnvironmentalQualityStatus.missing:
        return 'Expected measurement is unavailable.';
      case EnvironmentalQualityStatus.unknown:
        return 'Measurement quality has not been established.';
    }
  }

  bool get isValid => this == EnvironmentalQualityStatus.valid;

  bool get isEstimated => this == EnvironmentalQualityStatus.estimated;

  bool get isMissing => this == EnvironmentalQualityStatus.missing;

  bool get isInvalid => this == EnvironmentalQualityStatus.invalid;

  bool get requiresReview =>
      this == EnvironmentalQualityStatus.suspect ||
      this == EnvironmentalQualityStatus.unknown;

  bool get isPotentiallyUsable =>
      this == EnvironmentalQualityStatus.valid ||
      this == EnvironmentalQualityStatus.estimated;

  bool get shouldExcludeByDefault =>
      this == EnvironmentalQualityStatus.invalid ||
      this == EnvironmentalQualityStatus.missing;
}

class EnvironmentalQualityStatusResolver {
  const EnvironmentalQualityStatusResolver._();

  static EnvironmentalQualityStatus fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalQualityStatus.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final status in EnvironmentalQualityStatus.values) {
      if (status.name.toLowerCase() == normalized) {
        return status;
      }
    }

    return EnvironmentalQualityStatus.unknown;
  }
}
