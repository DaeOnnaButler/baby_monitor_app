import 'environmental_unit.dart';

/// Result of a deterministic environmental unit conversion.
///
/// The original measurement is preserved for reproducibility.
class EnvironmentalUnitConversion {
  static const int schemaVersion = 1;

  final double originalValue;

  final EnvironmentalUnit originalUnit;

  final double convertedValue;

  final EnvironmentalUnit convertedUnit;

  final String conversionVersion;

  EnvironmentalUnitConversion({
    required this.originalValue,
    required this.originalUnit,
    required this.convertedValue,
    required this.convertedUnit,
    required this.conversionVersion,
  }) {
    if (!originalValue.isFinite || !convertedValue.isFinite) {
      throw ArgumentError(
        'Conversion values must be finite.',
      );
    }

    if (conversionVersion.trim().isEmpty) {
      throw ArgumentError(
        'Conversion version cannot be empty.',
      );
    }

    if (originalUnit == convertedUnit && originalValue != convertedValue) {
      throw ArgumentError(
        'Identity conversions must preserve the value.',
      );
    }
  }

  bool get wasConverted => originalUnit != convertedUnit;

  bool get isIdentity => !wasConverted;

  String get originalDisplayValue => '$originalValue ${originalUnit.symbol}';

  String get convertedDisplayValue => '$convertedValue ${convertedUnit.symbol}';

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'originalValue': originalValue,
      'originalUnit': originalUnit.name,
      'convertedValue': convertedValue,
      'convertedUnit': convertedUnit.name,
      'conversionVersion': conversionVersion,
      'wasConverted': wasConverted,
    };
  }
}
