/// Physical and reporting units supported by the
/// SoundScope environmental monitoring infrastructure.
enum EnvironmentalUnit {
  decibel,
  decibelA,
  decibelC,
  celsius,
  fahrenheit,
  kelvin,
  percentRelativeHumidity,
  hectopascal,
  pascal,
  kilopascal,
  microgramsPerCubicMeter,
  milligramsPerCubicMeter,
  partsPerMillion,
  partsPerBillion,
  lux,
  metersPerSecondSquared,
  millimetersPerSecond,
  dimensionless,
  vendorSpecific,
  unknown,
}

extension EnvironmentalUnitExtension on EnvironmentalUnit {
  String get symbol {
    switch (this) {
      case EnvironmentalUnit.decibel:
        return 'dB';
      case EnvironmentalUnit.decibelA:
        return 'dBA';
      case EnvironmentalUnit.decibelC:
        return 'dBC';
      case EnvironmentalUnit.celsius:
        return '°C';
      case EnvironmentalUnit.fahrenheit:
        return '°F';
      case EnvironmentalUnit.kelvin:
        return 'K';
      case EnvironmentalUnit.percentRelativeHumidity:
        return '% RH';
      case EnvironmentalUnit.hectopascal:
        return 'hPa';
      case EnvironmentalUnit.pascal:
        return 'Pa';
      case EnvironmentalUnit.kilopascal:
        return 'kPa';
      case EnvironmentalUnit.microgramsPerCubicMeter:
        return 'µg/m³';
      case EnvironmentalUnit.milligramsPerCubicMeter:
        return 'mg/m³';
      case EnvironmentalUnit.partsPerMillion:
        return 'ppm';
      case EnvironmentalUnit.partsPerBillion:
        return 'ppb';
      case EnvironmentalUnit.lux:
        return 'lx';
      case EnvironmentalUnit.metersPerSecondSquared:
        return 'm/s²';
      case EnvironmentalUnit.millimetersPerSecond:
        return 'mm/s';
      case EnvironmentalUnit.dimensionless:
        return '1';
      case EnvironmentalUnit.vendorSpecific:
        return 'Vendor-specific';
      case EnvironmentalUnit.unknown:
        return 'Unknown';
    }
  }

  bool get isAcousticUnit =>
      this == EnvironmentalUnit.decibel ||
      this == EnvironmentalUnit.decibelA ||
      this == EnvironmentalUnit.decibelC;

  bool get isTemperatureUnit =>
      this == EnvironmentalUnit.celsius ||
      this == EnvironmentalUnit.fahrenheit ||
      this == EnvironmentalUnit.kelvin;

  bool get isPressureUnit =>
      this == EnvironmentalUnit.hectopascal ||
      this == EnvironmentalUnit.pascal ||
      this == EnvironmentalUnit.kilopascal;

  bool get isMassConcentrationUnit =>
      this == EnvironmentalUnit.microgramsPerCubicMeter ||
      this == EnvironmentalUnit.milligramsPerCubicMeter;

  bool get isMixingRatioUnit =>
      this == EnvironmentalUnit.partsPerMillion ||
      this == EnvironmentalUnit.partsPerBillion;

  bool get isStandardized =>
      this != EnvironmentalUnit.vendorSpecific &&
      this != EnvironmentalUnit.unknown;
}

class EnvironmentalUnitResolver {
  const EnvironmentalUnitResolver._();

  static EnvironmentalUnit fromValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalUnit.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final unit in EnvironmentalUnit.values) {
      if (unit.name.toLowerCase() == normalized ||
          unit.symbol.toLowerCase() == normalized) {
        return unit;
      }
    }

    switch (normalized) {
      case 'db(a)':
        return EnvironmentalUnit.decibelA;
      case 'db(c)':
        return EnvironmentalUnit.decibelC;
      case 'ug/m3':
      case 'ug/m³':
      case 'μg/m³':
      case 'μg/m3':
      case 'µg/m3':
        return EnvironmentalUnit.microgramsPerCubicMeter;
      case 'mg/m3':
        return EnvironmentalUnit.milligramsPerCubicMeter;
      case 'percent rh':
      case '%rh':
        return EnvironmentalUnit.percentRelativeHumidity;
      case 'lux':
        return EnvironmentalUnit.lux;
      case 'm/s2':
        return EnvironmentalUnit.metersPerSecondSquared;
      case 'mbar':
        return EnvironmentalUnit.hectopascal;
      default:
        return EnvironmentalUnit.unknown;
    }
  }
}
