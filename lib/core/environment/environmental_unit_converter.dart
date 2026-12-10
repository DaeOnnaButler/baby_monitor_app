import '../../models/environment/environmental_unit.dart';
import '../../models/environment/environmental_measurement_type.dart';
import '../../models/environment/environmental_unit_conversion.dart';

/// Deterministic environmental unit conversions.
///
/// Only conversions between compatible physical
/// quantities are supported.
///
/// Physical range validation is handled separately.
class EnvironmentalUnitConverter {
  static const String conversionVersion = 'soundscope-environment-units-v1';

  const EnvironmentalUnitConverter();

  bool canConvert({
    required EnvironmentalUnit from,
    required EnvironmentalUnit to,
  }) {
    if (!from.isStandardized || !to.isStandardized) {
      return false;
    }

    if (from == to) {
      return true;
    }

    if (from.isTemperatureUnit && to.isTemperatureUnit) {
      return true;
    }

    if (from.isPressureUnit && to.isPressureUnit) {
      return true;
    }

    if (from.isMassConcentrationUnit && to.isMassConcentrationUnit) {
      return true;
    }

    if (from.isMixingRatioUnit && to.isMixingRatioUnit) {
      return true;
    }

    return false;
  }

  EnvironmentalUnitConversion convert({
    required double value,
    required EnvironmentalUnit from,
    required EnvironmentalUnit to,
  }) {
    if (!value.isFinite) {
      throw ArgumentError(
        'Measurement value must be finite.',
      );
    }

    if (!canConvert(from: from, to: to)) {
      throw UnsupportedError(
        'Cannot convert ${from.symbol} '
        'to ${to.symbol}.',
      );
    }

    double convertedValue;

    if (from == to) {
      convertedValue = value;
    } else if (from.isTemperatureUnit) {
      convertedValue = _convertTemperature(
        value,
        from,
        to,
      );
    } else if (from.isPressureUnit) {
      convertedValue = _convertPressure(
        value,
        from,
        to,
      );
    } else if (from.isMassConcentrationUnit) {
      convertedValue = _convertMassConcentration(
        value,
        from,
        to,
      );
    } else if (from.isMixingRatioUnit) {
      convertedValue = _convertMixingRatio(
        value,
        from,
        to,
      );
    } else {
      throw UnsupportedError(
        'Unsupported environmental conversion.',
      );
    }

    if (!convertedValue.isFinite) {
      throw StateError(
        'Conversion produced a non-finite value.',
      );
    }

    return EnvironmentalUnitConversion(
      originalValue: value,
      originalUnit: from,
      convertedValue: convertedValue,
      convertedUnit: to,
      conversionVersion: conversionVersion,
    );
  }

  /// Converts a measurement into a compatible target unit.
  ///
  /// Both units must be supported by the measurement type.
  EnvironmentalUnitConversion convertForType({
    required EnvironmentalMeasurementType type,
    required double value,
    required EnvironmentalUnit from,
    required EnvironmentalUnit to,
  }) {
    if (type == EnvironmentalMeasurementType.unknown ||
        type == EnvironmentalMeasurementType.custom) {
      throw UnsupportedError(
        'Automatic conversion requires a known '
        'standardized measurement type.',
      );
    }

    if (!type.supportsUnit(from) || !type.supportsUnit(to)) {
      throw ArgumentError(
        'Units are incompatible with ${type.label}.',
      );
    }

    return convert(
      value: value,
      from: from,
      to: to,
    );
  }

  bool canConvertToPreferredUnit({
    required EnvironmentalMeasurementType type,
    required EnvironmentalUnit from,
  }) {
    if (type == EnvironmentalMeasurementType.unknown ||
        type == EnvironmentalMeasurementType.custom) {
      return false;
    }

    final target = type.preferredUnit;

    return type.supportsUnit(from) &&
        type.supportsUnit(target) &&
        canConvert(from: from, to: target);
  }

  EnvironmentalUnitConversion convertToPreferredUnit({
    required EnvironmentalMeasurementType type,
    required double value,
    required EnvironmentalUnit from,
  }) {
    if (!canConvertToPreferredUnit(
      type: type,
      from: from,
    )) {
      throw UnsupportedError(
        'No supported preferred-unit conversion '
        'for ${type.label} from ${from.symbol}.',
      );
    }

    return convertForType(
      type: type,
      value: value,
      from: from,
      to: type.preferredUnit,
    );
  }

  double _convertTemperature(
    double value,
    EnvironmentalUnit from,
    EnvironmentalUnit to,
  ) {
    final double celsius;

    switch (from) {
      case EnvironmentalUnit.celsius:
        celsius = value;
        break;

      case EnvironmentalUnit.fahrenheit:
        celsius = (value - 32) * (5 / 9);
        break;

      case EnvironmentalUnit.kelvin:
        celsius = value - 273.15;
        break;

      default:
        throw ArgumentError(
          'Invalid temperature source unit.',
        );
    }

    switch (to) {
      case EnvironmentalUnit.celsius:
        return celsius;

      case EnvironmentalUnit.fahrenheit:
        return celsius * (9 / 5) + 32;

      case EnvironmentalUnit.kelvin:
        return celsius + 273.15;

      default:
        throw ArgumentError(
          'Invalid temperature target unit.',
        );
    }
  }

  double _convertPressure(
    double value,
    EnvironmentalUnit from,
    EnvironmentalUnit to,
  ) {
    final double pascals;

    switch (from) {
      case EnvironmentalUnit.pascal:
        pascals = value;
        break;

      case EnvironmentalUnit.hectopascal:
        pascals = value * 100;
        break;

      case EnvironmentalUnit.kilopascal:
        pascals = value * 1000;
        break;

      default:
        throw ArgumentError(
          'Invalid pressure source unit.',
        );
    }

    switch (to) {
      case EnvironmentalUnit.pascal:
        return pascals;

      case EnvironmentalUnit.hectopascal:
        return pascals / 100;

      case EnvironmentalUnit.kilopascal:
        return pascals / 1000;

      default:
        throw ArgumentError(
          'Invalid pressure target unit.',
        );
    }
  }

  double _convertMassConcentration(
    double value,
    EnvironmentalUnit from,
    EnvironmentalUnit to,
  ) {
    if (from == EnvironmentalUnit.milligramsPerCubicMeter &&
        to == EnvironmentalUnit.microgramsPerCubicMeter) {
      return value * 1000;
    }

    if (from == EnvironmentalUnit.microgramsPerCubicMeter &&
        to == EnvironmentalUnit.milligramsPerCubicMeter) {
      return value / 1000;
    }

    throw UnsupportedError(
      'Unsupported mass concentration conversion.',
    );
  }

  double _convertMixingRatio(
    double value,
    EnvironmentalUnit from,
    EnvironmentalUnit to,
  ) {
    if (from == EnvironmentalUnit.partsPerMillion &&
        to == EnvironmentalUnit.partsPerBillion) {
      return value * 1000;
    }

    if (from == EnvironmentalUnit.partsPerBillion &&
        to == EnvironmentalUnit.partsPerMillion) {
      return value / 1000;
    }

    throw UnsupportedError(
      'Unsupported mixing ratio conversion.',
    );
  }
}
