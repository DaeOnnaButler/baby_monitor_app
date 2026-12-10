enum EnvironmentalQualityFlag {
  simulatedData,
  estimatedValue,
  interpolatedValue,
  imputedValue,
  missingValue,
  nonFiniteValue,
  outsidePhysicalRange,
  outsideSensorRange,
  belowDetectionLimit,
  aboveDetectionLimit,
  sensorSaturation,
  sensorWarmup,
  sensorOffline,
  sensorError,
  calibrationUnknown,
  calibrationExpired,
  calibrationInProgress,
  timestampUncertain,
  clockDriftSuspected,
  timestampAdjusted,
  delayedTransmission,
  incompleteAggregation,
  aggregationIntervalUnknown,
  duplicateMeasurement,
  unitUnknown,
  unitConverted,
  measurementMethodUnknown,
  environmentalInterference,
  manuallyEntered,
  manuallyCorrected,
  vendorQualityWarning,
  vendorQualityError,
  unknownVendorFlag,
}

extension EnvironmentalQualityFlagExtension on EnvironmentalQualityFlag {
  String get label {
    switch (this) {
      case EnvironmentalQualityFlag.simulatedData:
        return 'Simulated data';
      case EnvironmentalQualityFlag.estimatedValue:
        return 'Estimated value';
      case EnvironmentalQualityFlag.interpolatedValue:
        return 'Interpolated value';
      case EnvironmentalQualityFlag.imputedValue:
        return 'Imputed value';
      case EnvironmentalQualityFlag.missingValue:
        return 'Missing value';
      case EnvironmentalQualityFlag.nonFiniteValue:
        return 'Non-finite value';
      case EnvironmentalQualityFlag.outsidePhysicalRange:
        return 'Outside physical range';
      case EnvironmentalQualityFlag.outsideSensorRange:
        return 'Outside sensor range';
      case EnvironmentalQualityFlag.belowDetectionLimit:
        return 'Below detection limit';
      case EnvironmentalQualityFlag.aboveDetectionLimit:
        return 'Above detection limit';
      case EnvironmentalQualityFlag.sensorSaturation:
        return 'Sensor saturation';
      case EnvironmentalQualityFlag.sensorWarmup:
        return 'Sensor warm-up';
      case EnvironmentalQualityFlag.sensorOffline:
        return 'Sensor offline';
      case EnvironmentalQualityFlag.sensorError:
        return 'Sensor error';
      case EnvironmentalQualityFlag.calibrationUnknown:
        return 'Calibration unknown';
      case EnvironmentalQualityFlag.calibrationExpired:
        return 'Calibration expired';
      case EnvironmentalQualityFlag.calibrationInProgress:
        return 'Calibration in progress';
      case EnvironmentalQualityFlag.timestampUncertain:
        return 'Timestamp uncertain';
      case EnvironmentalQualityFlag.clockDriftSuspected:
        return 'Clock drift suspected';
      case EnvironmentalQualityFlag.timestampAdjusted:
        return 'Timestamp adjusted';
      case EnvironmentalQualityFlag.delayedTransmission:
        return 'Delayed transmission';
      case EnvironmentalQualityFlag.incompleteAggregation:
        return 'Incomplete aggregation';
      case EnvironmentalQualityFlag.aggregationIntervalUnknown:
        return 'Aggregation interval unknown';
      case EnvironmentalQualityFlag.duplicateMeasurement:
        return 'Duplicate measurement';
      case EnvironmentalQualityFlag.unitUnknown:
        return 'Unknown measurement unit';
      case EnvironmentalQualityFlag.unitConverted:
        return 'Unit converted';
      case EnvironmentalQualityFlag.measurementMethodUnknown:
        return 'Measurement method unknown';
      case EnvironmentalQualityFlag.environmentalInterference:
        return 'Potential environmental interference';
      case EnvironmentalQualityFlag.manuallyEntered:
        return 'Manually entered';
      case EnvironmentalQualityFlag.manuallyCorrected:
        return 'Manually corrected';
      case EnvironmentalQualityFlag.vendorQualityWarning:
        return 'Vendor quality warning';
      case EnvironmentalQualityFlag.vendorQualityError:
        return 'Vendor quality error';
      case EnvironmentalQualityFlag.unknownVendorFlag:
        return 'Unknown vendor quality flag';
    }
  }

  bool get indicatesSyntheticData =>
      this == EnvironmentalQualityFlag.simulatedData;

  bool get indicatesDerivedValue =>
      this == EnvironmentalQualityFlag.estimatedValue ||
      this == EnvironmentalQualityFlag.interpolatedValue ||
      this == EnvironmentalQualityFlag.imputedValue;

  bool get indicatesTimestampConcern =>
      this == EnvironmentalQualityFlag.timestampUncertain ||
      this == EnvironmentalQualityFlag.clockDriftSuspected ||
      this == EnvironmentalQualityFlag.timestampAdjusted;

  bool get indicatesCalibrationConcern =>
      this == EnvironmentalQualityFlag.calibrationUnknown ||
      this == EnvironmentalQualityFlag.calibrationExpired ||
      this == EnvironmentalQualityFlag.calibrationInProgress;

  bool get indicatesSensorConcern =>
      this == EnvironmentalQualityFlag.sensorSaturation ||
      this == EnvironmentalQualityFlag.sensorWarmup ||
      this == EnvironmentalQualityFlag.sensorOffline ||
      this == EnvironmentalQualityFlag.sensorError ||
      this == EnvironmentalQualityFlag.outsideSensorRange;

  bool get indicatesInvalidValue =>
      this == EnvironmentalQualityFlag.nonFiniteValue ||
      this == EnvironmentalQualityFlag.outsidePhysicalRange;
}

class EnvironmentalQualityFlagResolver {
  const EnvironmentalQualityFlagResolver._();

  static EnvironmentalQualityFlag? fromValue(
    String? value,
  ) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final normalized = value.trim().toLowerCase();

    for (final flag in EnvironmentalQualityFlag.values) {
      if (flag.name.toLowerCase() == normalized) {
        return flag;
      }
    }

    return null;
  }
}
