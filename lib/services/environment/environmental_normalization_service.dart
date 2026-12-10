import '../../core/environment/environmental_unit_converter.dart';
import '../../core/environment/environmental_measurement_validator.dart';
import '../../models/environment/environmental_measurement.dart';
import '../../models/environment/environmental_unit.dart';
import '../../models/environment/environmental_unit_conversion.dart';
import '../../models/environment/environmental_quality_assessment.dart';
import '../../models/environment/environmental_quality_status.dart';
import '../../models/environment/environmental_quality_flag.dart';
import '../../models/environment/environmental_validation_result.dart';
import '../../models/environment/environmental_normalization_result.dart';

/// Normalizes environmental measurements while preserving
/// original values, timestamps, quality, and provenance.
///
/// This service does not establish sensor calibration,
/// research eligibility, or participant authorization.
class EnvironmentalNormalizationService {
  static const String normalizationVersion =
      'soundscope-environment-normalization-v1';

  final EnvironmentalUnitConverter converter;

  final EnvironmentalMeasurementValidator validator;

  const EnvironmentalNormalizationService({
    this.converter = const EnvironmentalUnitConverter(),
    this.validator = const EnvironmentalMeasurementValidator(),
  });

  EnvironmentalNormalizationResult normalize(
    EnvironmentalMeasurement measurement, {
    DateTime? normalizedAt,
  }) {
    final timestamp = (normalizedAt ?? DateTime.now()).toUtc();

    final originalValidation = validator.validate(
      measurement,
      validatedAt: timestamp,
    );

    EnvironmentalUnitConversion? conversion;

    var status = EnvironmentalNormalizationStatus.unchanged;

    String? message;

    if (originalValidation.hasErrors || measurement.isInvalid) {
      status = EnvironmentalNormalizationStatus.rejected;

      message = 'Measurement contains validation errors '
          'or was previously classified as invalid.';
    } else if (!measurement.hasValue) {
      status = EnvironmentalNormalizationStatus.skipped;

      message = 'No numerical value is available for conversion.';
    } else if (measurement.usesPreferredUnit) {
      message = 'Measurement already uses its preferred unit.';
    } else if (!converter.canConvertToPreferredUnit(
      type: measurement.type,
      from: measurement.unit,
    )) {
      status = EnvironmentalNormalizationStatus.skipped;

      message = 'No supported preferred-unit conversion exists.';
    } else {
      try {
        conversion = converter.convertToPreferredUnit(
          type: measurement.type,
          value: measurement.value!,
          from: measurement.unit,
        );

        if (conversion.wasConverted) {
          status = EnvironmentalNormalizationStatus.converted;

          message = 'Measurement converted to its preferred unit.';
        }
      } on StateError {
        status = EnvironmentalNormalizationStatus.rejected;

        message = 'Unit conversion produced an invalid result.';
      }
    }

    var normalizedMeasurement = _buildMeasurement(
      measurement: measurement,
      conversion: conversion,
      quality: _mergeQuality(
        measurement: measurement,
        validations: [originalValidation],
        converted: conversion?.wasConverted ?? false,
        rejected: status == EnvironmentalNormalizationStatus.rejected,
        assessedAt: timestamp,
      ),
    );

    final normalizedValidation = validator.validate(
      normalizedMeasurement,
      validatedAt: timestamp,
    );

    if (normalizedValidation.hasErrors) {
      status = EnvironmentalNormalizationStatus.rejected;

      message = 'Measurement failed post-normalization validation.';
    }

    normalizedMeasurement = _buildMeasurement(
      measurement: measurement,
      conversion: conversion,
      quality: _mergeQuality(
        measurement: measurement,
        validations: [
          originalValidation,
          normalizedValidation,
        ],
        converted: conversion?.wasConverted ?? false,
        rejected: status == EnvironmentalNormalizationStatus.rejected,
        assessedAt: timestamp,
      ),
    );

    return EnvironmentalNormalizationResult(
      originalMeasurement: measurement,
      normalizedMeasurement: normalizedMeasurement,
      originalValidation: originalValidation,
      normalizedValidation: normalizedValidation,
      conversion: conversion,
      status: status,
      normalizationVersion: normalizationVersion,
      normalizedAt: timestamp,
      message: message,
    );
  }

  EnvironmentalQualityAssessment _mergeQuality({
    required EnvironmentalMeasurement measurement,
    required List<EnvironmentalValidationResult> validations,
    required bool converted,
    required bool rejected,
    required DateTime assessedAt,
  }) {
    final flags = <EnvironmentalQualityFlag>{
      ...measurement.quality.flags,
    };

    var hasErrors = rejected;
    var hasWarnings = false;

    for (final validation in validations) {
      hasErrors = hasErrors || validation.hasErrors;
      hasWarnings = hasWarnings || validation.hasWarnings;

      for (final flag in validation.flags) {
        // Missing-value flags are only compatible
        // with missing quality status.
        if (flag == EnvironmentalQualityFlag.missingValue &&
            !measurement.isMissing) {
          continue;
        }

        flags.add(flag);
      }
    }

    if (converted) {
      flags.add(
        EnvironmentalQualityFlag.unitConverted,
      );
    }

    var status = measurement.quality.status;

    // Preserve missing records as missing.
    if (measurement.isMissing) {
      status = EnvironmentalQualityStatus.missing;
    } else if (hasErrors ||
        measurement.isInvalid ||
        flags.any((flag) => flag.indicatesInvalidValue)) {
      status = EnvironmentalQualityStatus.invalid;
    } else if (hasWarnings && status == EnvironmentalQualityStatus.valid) {
      status = EnvironmentalQualityStatus.suspect;
    }

    // Physical validation alone never upgrades unknown
    // or suspect measurements to valid.
    return EnvironmentalQualityAssessment(
      status: status,
      flags: flags,
      vendorQualityCodes: measurement.quality.vendorQualityCodes,
      notes: measurement.quality.notes,
      validationVersion: EnvironmentalMeasurementValidator.validationVersion,
      assessedAt: assessedAt,
    );
  }

  EnvironmentalMeasurement _buildMeasurement({
    required EnvironmentalMeasurement measurement,
    required EnvironmentalQualityAssessment quality,
    EnvironmentalUnitConversion? conversion,
  }) {
    final converted = conversion?.wasConverted ?? false;

    final targetUnit = converted ? conversion!.convertedUnit : measurement.unit;

    final targetValue =
        converted ? conversion!.convertedValue : measurement.value;

    return EnvironmentalMeasurement(
      id: measurement.id,
      type: measurement.type,
      value: targetValue,
      unit: targetUnit,
      measuredAt: measurement.measuredAt,
      createdAt: measurement.createdAt,
      aggregationStartedAt: measurement.aggregationStartedAt,
      aggregationEndedAt: measurement.aggregationEndedAt,
      timestampUncertainty: measurement.timestampUncertainty,
      quality: quality,
      provenance: measurement.provenance,
      researchSessionId: measurement.researchSessionId,
      customMeasurementName: measurement.customMeasurementName,
      customUnitLabel: converted ? null : measurement.customUnitLabel,
      originalValue:
          measurement.originalValue ?? (converted ? measurement.value : null),
      originalUnit: measurement.originalValue != null
          ? measurement.originalUnit
          : converted
              ? measurement.unit.symbol
              : measurement.originalUnit,
      originalTimestamp: measurement.originalTimestamp,
    );
  }

  List<EnvironmentalNormalizationResult> normalizeAll(
    Iterable<EnvironmentalMeasurement> measurements, {
    DateTime? normalizedAt,
  }) {
    final timestamp = (normalizedAt ?? DateTime.now()).toUtc();

    return List.unmodifiable(
      measurements.map(
        (measurement) => normalize(
          measurement,
          normalizedAt: timestamp,
        ),
      ),
    );
  }
}
