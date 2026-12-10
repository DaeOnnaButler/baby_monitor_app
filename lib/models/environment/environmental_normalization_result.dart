import 'environmental_measurement.dart';
import 'environmental_unit_conversion.dart';
import 'environmental_validation_result.dart';

enum EnvironmentalNormalizationStatus {
  unchanged,
  converted,
  skipped,
  rejected,
}

/// Preserves the original environmental measurement
/// alongside its normalized representation.
class EnvironmentalNormalizationResult {
  static const int schemaVersion = 1;

  final EnvironmentalMeasurement originalMeasurement;

  final EnvironmentalMeasurement normalizedMeasurement;

  final EnvironmentalValidationResult originalValidation;

  final EnvironmentalValidationResult normalizedValidation;

  final EnvironmentalUnitConversion? conversion;

  final EnvironmentalNormalizationStatus status;

  final String normalizationVersion;

  final DateTime normalizedAt;

  final String? message;

  EnvironmentalNormalizationResult({
    required this.originalMeasurement,
    required this.normalizedMeasurement,
    required this.originalValidation,
    required this.normalizedValidation,
    required this.status,
    required this.normalizationVersion,
    required DateTime normalizedAt,
    this.conversion,
    this.message,
  }) : normalizedAt = normalizedAt.toUtc() {
    if (originalMeasurement.id != normalizedMeasurement.id) {
      throw ArgumentError(
        'Normalization must preserve measurement identity.',
      );
    }

    if (originalMeasurement.type != normalizedMeasurement.type) {
      throw ArgumentError(
        'Normalization cannot change measurement type.',
      );
    }

    if (originalMeasurement.measuredAt != normalizedMeasurement.measuredAt) {
      throw ArgumentError(
        'Normalization cannot change measurement time.',
      );
    }

    if (originalMeasurement.isSynthetic != normalizedMeasurement.isSynthetic) {
      throw ArgumentError(
        'Normalization must preserve synthetic classification.',
      );
    }

    if (originalValidation.measurementId != originalMeasurement.id ||
        normalizedValidation.measurementId != normalizedMeasurement.id) {
      throw ArgumentError(
        'Validation results must match measurement identity.',
      );
    }

    if (normalizationVersion.trim().isEmpty) {
      throw ArgumentError(
        'Normalization version cannot be empty.',
      );
    }

    if (status == EnvironmentalNormalizationStatus.converted &&
        (conversion == null || !conversion!.wasConverted)) {
      throw ArgumentError(
        'Converted results require a unit conversion.',
      );
    }

    if (conversion != null &&
        (conversion!.originalValue != originalMeasurement.value ||
            conversion!.originalUnit != originalMeasurement.unit ||
            conversion!.convertedValue != normalizedMeasurement.value ||
            conversion!.convertedUnit != normalizedMeasurement.unit)) {
      throw ArgumentError(
        'Conversion does not match the measurements.',
      );
    }
  }

  bool get wasConverted => conversion?.wasConverted ?? false;

  bool get wasRejected => status == EnvironmentalNormalizationStatus.rejected;

  bool get wasSkipped => status == EnvironmentalNormalizationStatus.skipped;

  bool get isUnchanged => status == EnvironmentalNormalizationStatus.unchanged;

  bool get hasValidationErrors =>
      originalValidation.hasErrors || normalizedValidation.hasErrors;

  bool get hasValidationWarnings =>
      originalValidation.hasWarnings || normalizedValidation.hasWarnings;

  bool get requiresReview =>
      wasRejected ||
      originalValidation.requiresReview ||
      normalizedValidation.requiresReview ||
      normalizedMeasurement.requiresReview;

  bool get isSynthetic => normalizedMeasurement.isSynthetic;

  Map<String, Object?> toJson({
    bool includeSourceFileName = false,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'status': status.name,
      'normalizationVersion': normalizationVersion,
      'normalizedAt': normalizedAt.toIso8601String(),
      'message': message,
      'originalMeasurement': originalMeasurement.toJson(
        includeSourceFileName: includeSourceFileName,
      ),
      'normalizedMeasurement': normalizedMeasurement.toJson(
        includeSourceFileName: includeSourceFileName,
      ),
      'originalValidation': originalValidation.toJson(),
      'normalizedValidation': normalizedValidation.toJson(),
      'conversion': conversion?.toJson(),
      'wasConverted': wasConverted,
      'requiresReview': requiresReview,
    };
  }
}
