import 'environmental_category.dart';
import 'environmental_unit.dart';

enum EnvironmentalMeasurementType {
  soundLevelAWeighted,
  equivalentSoundLevelAWeighted,
  maximumSoundLevelAWeighted,
  peakSoundPressureLevel,
  temperature,
  relativeHumidity,
  atmosphericPressure,
  pm1,
  pm25,
  pm4,
  pm10,
  carbonDioxide,
  equivalentCarbonDioxide,
  totalVolatileOrganicCompounds,
  carbonMonoxide,
  nitrogenDioxide,
  ozone,
  sulfurDioxide,
  hydrogenSulfide,
  ammonia,
  lightIntensity,
  vibrationAcceleration,
  vibrationVelocity,
  custom,
  unknown,
}

extension EnvironmentalMeasurementTypeExtension
    on EnvironmentalMeasurementType {
  String get label {
    switch (this) {
      case EnvironmentalMeasurementType.soundLevelAWeighted:
        return 'A-weighted sound level';
      case EnvironmentalMeasurementType.equivalentSoundLevelAWeighted:
        return 'Equivalent A-weighted sound level';
      case EnvironmentalMeasurementType.maximumSoundLevelAWeighted:
        return 'Maximum A-weighted sound level';
      case EnvironmentalMeasurementType.peakSoundPressureLevel:
        return 'Peak sound pressure level';
      case EnvironmentalMeasurementType.temperature:
        return 'Temperature';
      case EnvironmentalMeasurementType.relativeHumidity:
        return 'Relative humidity';
      case EnvironmentalMeasurementType.atmosphericPressure:
        return 'Atmospheric pressure';
      case EnvironmentalMeasurementType.pm1:
        return 'PM1';
      case EnvironmentalMeasurementType.pm25:
        return 'PM2.5';
      case EnvironmentalMeasurementType.pm4:
        return 'PM4';
      case EnvironmentalMeasurementType.pm10:
        return 'PM10';
      case EnvironmentalMeasurementType.carbonDioxide:
        return 'Carbon dioxide';
      case EnvironmentalMeasurementType.equivalentCarbonDioxide:
        return 'Equivalent carbon dioxide';
      case EnvironmentalMeasurementType.totalVolatileOrganicCompounds:
        return 'Total volatile organic compounds';
      case EnvironmentalMeasurementType.carbonMonoxide:
        return 'Carbon monoxide';
      case EnvironmentalMeasurementType.nitrogenDioxide:
        return 'Nitrogen dioxide';
      case EnvironmentalMeasurementType.ozone:
        return 'Ozone';
      case EnvironmentalMeasurementType.sulfurDioxide:
        return 'Sulfur dioxide';
      case EnvironmentalMeasurementType.hydrogenSulfide:
        return 'Hydrogen sulfide';
      case EnvironmentalMeasurementType.ammonia:
        return 'Ammonia';
      case EnvironmentalMeasurementType.lightIntensity:
        return 'Light intensity';
      case EnvironmentalMeasurementType.vibrationAcceleration:
        return 'Vibration acceleration';
      case EnvironmentalMeasurementType.vibrationVelocity:
        return 'Vibration velocity';
      case EnvironmentalMeasurementType.custom:
        return 'Custom measurement';
      case EnvironmentalMeasurementType.unknown:
        return 'Unknown measurement';
    }
  }

  EnvironmentalCategory get category {
    switch (this) {
      case EnvironmentalMeasurementType.soundLevelAWeighted:
      case EnvironmentalMeasurementType.equivalentSoundLevelAWeighted:
      case EnvironmentalMeasurementType.maximumSoundLevelAWeighted:
      case EnvironmentalMeasurementType.peakSoundPressureLevel:
        return EnvironmentalCategory.acoustic;

      case EnvironmentalMeasurementType.temperature:
      case EnvironmentalMeasurementType.relativeHumidity:
      case EnvironmentalMeasurementType.atmosphericPressure:
        return EnvironmentalCategory.atmospheric;

      case EnvironmentalMeasurementType.pm1:
      case EnvironmentalMeasurementType.pm25:
      case EnvironmentalMeasurementType.pm4:
      case EnvironmentalMeasurementType.pm10:
        return EnvironmentalCategory.particulate;

      case EnvironmentalMeasurementType.carbonDioxide:
      case EnvironmentalMeasurementType.equivalentCarbonDioxide:
      case EnvironmentalMeasurementType.totalVolatileOrganicCompounds:
      case EnvironmentalMeasurementType.carbonMonoxide:
      case EnvironmentalMeasurementType.nitrogenDioxide:
      case EnvironmentalMeasurementType.ozone:
      case EnvironmentalMeasurementType.sulfurDioxide:
      case EnvironmentalMeasurementType.hydrogenSulfide:
      case EnvironmentalMeasurementType.ammonia:
        return EnvironmentalCategory.chemical;

      case EnvironmentalMeasurementType.lightIntensity:
      case EnvironmentalMeasurementType.vibrationAcceleration:
      case EnvironmentalMeasurementType.vibrationVelocity:
        return EnvironmentalCategory.physical;

      case EnvironmentalMeasurementType.custom:
      case EnvironmentalMeasurementType.unknown:
        return EnvironmentalCategory.other;
    }
  }

  EnvironmentalUnit get preferredUnit {
    switch (this) {
      case EnvironmentalMeasurementType.soundLevelAWeighted:
      case EnvironmentalMeasurementType.equivalentSoundLevelAWeighted:
      case EnvironmentalMeasurementType.maximumSoundLevelAWeighted:
        return EnvironmentalUnit.decibelA;

      case EnvironmentalMeasurementType.peakSoundPressureLevel:
        return EnvironmentalUnit.decibel;

      case EnvironmentalMeasurementType.temperature:
        return EnvironmentalUnit.celsius;

      case EnvironmentalMeasurementType.relativeHumidity:
        return EnvironmentalUnit.percentRelativeHumidity;

      case EnvironmentalMeasurementType.atmosphericPressure:
        return EnvironmentalUnit.hectopascal;

      case EnvironmentalMeasurementType.pm1:
      case EnvironmentalMeasurementType.pm25:
      case EnvironmentalMeasurementType.pm4:
      case EnvironmentalMeasurementType.pm10:
        return EnvironmentalUnit.microgramsPerCubicMeter;

      case EnvironmentalMeasurementType.carbonDioxide:
      case EnvironmentalMeasurementType.equivalentCarbonDioxide:
      case EnvironmentalMeasurementType.carbonMonoxide:
      case EnvironmentalMeasurementType.nitrogenDioxide:
      case EnvironmentalMeasurementType.ozone:
      case EnvironmentalMeasurementType.sulfurDioxide:
      case EnvironmentalMeasurementType.hydrogenSulfide:
      case EnvironmentalMeasurementType.ammonia:
        return EnvironmentalUnit.partsPerMillion;

      case EnvironmentalMeasurementType.lightIntensity:
        return EnvironmentalUnit.lux;

      case EnvironmentalMeasurementType.vibrationAcceleration:
        return EnvironmentalUnit.metersPerSecondSquared;

      case EnvironmentalMeasurementType.vibrationVelocity:
        return EnvironmentalUnit.millimetersPerSecond;

      case EnvironmentalMeasurementType.totalVolatileOrganicCompounds:
      case EnvironmentalMeasurementType.custom:
        return EnvironmentalUnit.vendorSpecific;

      case EnvironmentalMeasurementType.unknown:
        return EnvironmentalUnit.unknown;
    }
  }

  bool get isAcoustic => category == EnvironmentalCategory.acoustic;

  bool get isParticulate => category == EnvironmentalCategory.particulate;

  bool get isChemical => category == EnvironmentalCategory.chemical;

  bool get isEstimatedIndicator =>
      this == EnvironmentalMeasurementType.equivalentCarbonDioxide;

  bool get requiresAggregationInterval =>
      this == EnvironmentalMeasurementType.equivalentSoundLevelAWeighted ||
      this == EnvironmentalMeasurementType.maximumSoundLevelAWeighted ||
      this == EnvironmentalMeasurementType.peakSoundPressureLevel;

  bool supportsUnit(EnvironmentalUnit unit) {
    switch (this) {
      case EnvironmentalMeasurementType.temperature:
        return unit.isTemperatureUnit;

      case EnvironmentalMeasurementType.atmosphericPressure:
        return unit.isPressureUnit;

      case EnvironmentalMeasurementType.pm1:
      case EnvironmentalMeasurementType.pm25:
      case EnvironmentalMeasurementType.pm4:
      case EnvironmentalMeasurementType.pm10:
        return unit.isMassConcentrationUnit;

      case EnvironmentalMeasurementType.carbonDioxide:
      case EnvironmentalMeasurementType.equivalentCarbonDioxide:
        return unit.isMixingRatioUnit;

      case EnvironmentalMeasurementType.carbonMonoxide:
      case EnvironmentalMeasurementType.nitrogenDioxide:
      case EnvironmentalMeasurementType.ozone:
      case EnvironmentalMeasurementType.sulfurDioxide:
      case EnvironmentalMeasurementType.hydrogenSulfide:
      case EnvironmentalMeasurementType.ammonia:
        return unit.isMixingRatioUnit || unit.isMassConcentrationUnit;

      case EnvironmentalMeasurementType.totalVolatileOrganicCompounds:
        return unit.isMixingRatioUnit ||
            unit.isMassConcentrationUnit ||
            unit == EnvironmentalUnit.vendorSpecific;

      case EnvironmentalMeasurementType.peakSoundPressureLevel:
        return unit.isAcousticUnit;

      case EnvironmentalMeasurementType.custom:
        return unit != EnvironmentalUnit.unknown;

      case EnvironmentalMeasurementType.unknown:
        return true;

      default:
        return unit == preferredUnit;
    }
  }
}

class EnvironmentalMeasurementTypeResolver {
  const EnvironmentalMeasurementTypeResolver._();

  static EnvironmentalMeasurementType fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return EnvironmentalMeasurementType.unknown;
    }

    final normalized = value.trim().toLowerCase();

    for (final type in EnvironmentalMeasurementType.values) {
      if (type.name.toLowerCase() == normalized) {
        return type;
      }
    }

    switch (normalized) {
      case 'pm1':
      case 'pm1.0':
        return EnvironmentalMeasurementType.pm1;
      case 'pm2.5':
      case 'pm_2_5':
        return EnvironmentalMeasurementType.pm25;
      case 'pm4':
      case 'pm4.0':
        return EnvironmentalMeasurementType.pm4;
      case 'pm10':
        return EnvironmentalMeasurementType.pm10;
      case 'co2':
        return EnvironmentalMeasurementType.carbonDioxide;
      case 'eco2':
        return EnvironmentalMeasurementType.equivalentCarbonDioxide;
      case 'tvoc':
        return EnvironmentalMeasurementType.totalVolatileOrganicCompounds;
      case 'co':
        return EnvironmentalMeasurementType.carbonMonoxide;
      case 'no2':
        return EnvironmentalMeasurementType.nitrogenDioxide;
      case 'o3':
        return EnvironmentalMeasurementType.ozone;
      case 'so2':
        return EnvironmentalMeasurementType.sulfurDioxide;
      case 'h2s':
        return EnvironmentalMeasurementType.hydrogenSulfide;
      case 'nh3':
        return EnvironmentalMeasurementType.ammonia;
      case 'rh':
        return EnvironmentalMeasurementType.relativeHumidity;
      case 'laeq':
        return EnvironmentalMeasurementType.equivalentSoundLevelAWeighted;
      case 'lamax':
        return EnvironmentalMeasurementType.maximumSoundLevelAWeighted;
      default:
        return EnvironmentalMeasurementType.unknown;
    }
  }
}
