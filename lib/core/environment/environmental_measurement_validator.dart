import '../../models/environment/environmental_measurement.dart';
import '../../models/environment/environmental_measurement_type.dart';
import '../../models/environment/environmental_unit.dart';
import '../../models/environment/environmental_quality_flag.dart';
import '../../models/environment/environmental_validation_result.dart';

/// General physical validation for environmental data.
///
/// These checks are not device calibration checks,
/// clinical thresholds, or study inclusion criteria.
class EnvironmentalMeasurementValidator {
  static const String validationVersion =
      'soundscope-environment-validation-v1';

  const EnvironmentalMeasurementValidator();

  EnvironmentalValidationResult validate(
    EnvironmentalMeasurement measurement, {
    DateTime? validatedAt,
  }) {
    final issues = <EnvironmentalValidationIssue>[];

    var wasEvaluated = false;

    void addError(
      EnvironmentalQualityFlag flag,
      String message,
    ) {
      issues.add(
        EnvironmentalValidationIssue(
          flag: flag,
          message: message,
          isError: true,
        ),
      );
    }

    void addWarning(
      EnvironmentalQualityFlag flag,
      String message,
    ) {
      issues.add(
        EnvironmentalValidationIssue(
          flag: flag,
          message: message,
        ),
      );
    }

    final value = measurement.value;
    final type = measurement.type;
    final unit = measurement.unit;

    if (value == null) {
      addWarning(
        EnvironmentalQualityFlag.missingValue,
        'No numerical value is available for '
        'physical validation.',
      );
    } else if (!value.isFinite) {
      addError(
        EnvironmentalQualityFlag.nonFiniteValue,
        'Measurement value is not finite.',
      );
    } else if (type == EnvironmentalMeasurementType.unknown ||
        type == EnvironmentalMeasurementType.custom) {
      addWarning(
        EnvironmentalQualityFlag.measurementMethodUnknown,
        'No standardized physical validation rule '
        'is available for this measurement type.',
      );
    } else if (!unit.isStandardized) {
      addWarning(
        EnvironmentalQualityFlag.measurementMethodUnknown,
        'Vendor-specific or unknown units require '
        'additional validation rules.',
      );
    } else {
      wasEvaluated = _hasPhysicalRule(type, unit);

      if (wasEvaluated) {
        final violation = _physicalRangeViolation(
          type: type,
          unit: unit,
          value: value,
        );

        if (violation != null) {
          addError(
            EnvironmentalQualityFlag.outsidePhysicalRange,
            violation,
          );
        }
      } else {
        addWarning(
          EnvironmentalQualityFlag.measurementMethodUnknown,
          'No physical range rule is available '
          'for this measurement and unit.',
        );
      }
    }

    if (type.requiresAggregationInterval &&
        !measurement.hasAggregationInterval) {
      addWarning(
        EnvironmentalQualityFlag.aggregationIntervalUnknown,
        'The measurement requires a documented '
        'aggregation interval.',
      );
    }

    if (unit == EnvironmentalUnit.unknown) {
      addWarning(
        EnvironmentalQualityFlag.unitUnknown,
        'Measurement unit has not been established.',
      );
    }

    return EnvironmentalValidationResult(
      measurementId: measurement.id,
      validationVersion: validationVersion,
      validatedAt: validatedAt ?? DateTime.now().toUtc(),
      wasEvaluated: wasEvaluated,
      issues: issues,
    );
  }

  bool _hasPhysicalRule(
    EnvironmentalMeasurementType type,
    EnvironmentalUnit unit,
  ) {
    if (type == EnvironmentalMeasurementType.temperature ||
        type == EnvironmentalMeasurementType.relativeHumidity ||
        type == EnvironmentalMeasurementType.atmosphericPressure ||
        type == EnvironmentalMeasurementType.lightIntensity) {
      return true;
    }

    if (type.isParticulate && unit.isMassConcentrationUnit) {
      return true;
    }

    if (type.isChemical &&
        (unit.isMixingRatioUnit || unit.isMassConcentrationUnit)) {
      return true;
    }

    return false;
  }

  String? _physicalRangeViolation({
    required EnvironmentalMeasurementType type,
    required EnvironmentalUnit unit,
    required double value,
  }) {
    if (type == EnvironmentalMeasurementType.temperature) {
      return _validateTemperature(value, unit);
    }

    if (type == EnvironmentalMeasurementType.relativeHumidity) {
      if (value < 0 || value > 100) {
        return 'Relative humidity falls outside '
            'the supported 0–100% RH reporting range.';
      }

      return null;
    }

    if (type == EnvironmentalMeasurementType.atmosphericPressure) {
      if (value <= 0) {
        return 'Atmospheric pressure must be '
            'greater than zero.';
      }

      return null;
    }

    if (type == EnvironmentalMeasurementType.lightIntensity) {
      if (value < 0) {
        return 'Light intensity cannot be negative.';
      }

      return null;
    }

    if (type.isParticulate && unit.isMassConcentrationUnit) {
      if (value < 0) {
        return 'Particulate concentration '
            'cannot be negative.';
      }

      return null;
    }

    if (type.isChemical) {
      if (unit.isMassConcentrationUnit) {
        if (value < 0) {
          return 'Gas mass concentration '
              'cannot be negative.';
        }

        return null;
      }

      if (unit.isMixingRatioUnit) {
        return _validateMixingRatio(value, unit);
      }
    }

    return null;
  }

  String? _validateTemperature(
    double value,
    EnvironmentalUnit unit,
  ) {
    final double minimum;

    switch (unit) {
      case EnvironmentalUnit.celsius:
        minimum = -273.15;
        break;

      case EnvironmentalUnit.fahrenheit:
        minimum = -459.67;
        break;

      case EnvironmentalUnit.kelvin:
        minimum = 0;
        break;

      default:
        return 'Unsupported temperature unit.';
    }

    if (value < minimum) {
      return 'Temperature is below absolute zero.';
    }

    return null;
  }

  String? _validateMixingRatio(
    double value,
    EnvironmentalUnit unit,
  ) {
    if (value < 0) {
      return 'Gas mixing ratio cannot be negative.';
    }

    switch (unit) {
      case EnvironmentalUnit.partsPerMillion:
        if (value > 1000000) {
          return 'Mixing ratio exceeds '
              '1,000,000 ppm.';
        }
        break;

      case EnvironmentalUnit.partsPerBillion:
        if (value > 1000000000) {
          return 'Mixing ratio exceeds '
              '1,000,000,000 ppb.';
        }
        break;

      default:
        return 'Unsupported mixing ratio unit.';
    }

    return null;
  }

  List<EnvironmentalValidationResult> validateAll(
    Iterable<EnvironmentalMeasurement> measurements, {
    DateTime? validatedAt,
  }) {
    final timestamp = validatedAt ?? DateTime.now().toUtc();

    return List.unmodifiable(
      measurements.map(
        (measurement) => validate(
          measurement,
          validatedAt: timestamp,
        ),
      ),
    );
  }
}
