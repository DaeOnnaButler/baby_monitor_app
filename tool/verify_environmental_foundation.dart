import 'dart:convert';
import 'dart:io';

import 'package:fetal_monitoring_app_new/models/environment/environmental_unit.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_measurement_type.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_provider_type.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_acquisition_method.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_data_origin.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_quality_status.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_quality_flag.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_quality_assessment.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_provenance.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_measurement.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_measurement_batch.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_validation_result.dart';
import 'package:fetal_monitoring_app_new/models/environment/environmental_normalization_result.dart';

import 'package:fetal_monitoring_app_new/core/environment/environmental_unit_converter.dart';
import 'package:fetal_monitoring_app_new/core/environment/environmental_measurement_validator.dart';
import 'package:fetal_monitoring_app_new/services/environment/environmental_normalization_service.dart';

var passed = 0;
var failed = 0;

final timestamp = DateTime.utc(2026, 1, 1, 12);

const converter = EnvironmentalUnitConverter();

const validator = EnvironmentalMeasurementValidator();

const normalizer = EnvironmentalNormalizationService();

void check(String name, bool Function() test) {
  try {
    if (!test()) {
      throw StateError('Condition returned false.');
    }

    passed++;
    stdout.writeln('PASS: $name');
  } catch (error) {
    failed++;
    stdout.writeln('FAIL: $name');
    stdout.writeln('      $error');
  }
}

bool near(
  double actual,
  double expected, {
  double tolerance = 1e-8,
}) {
  return (actual - expected).abs() <= tolerance;
}

bool throwsError(void Function() operation) {
  try {
    operation();
    return false;
  } catch (_) {
    return true;
  }
}

Map<String, dynamic> jsonRoundTrip(
  Map<String, Object?> value,
) {
  return Map<String, dynamic>.from(
    jsonDecode(jsonEncode(value)) as Map,
  );
}

EnvironmentalProvenance observedProvenance() {
  return EnvironmentalProvenance(
    providerType: EnvironmentalProviderType.ellona,
    acquisitionMethod: EnvironmentalAcquisitionMethod.csvImport,
    dataOrigin: EnvironmentalDataOrigin.observed,
    deviceId: 'DEMO-ENV-001',
    deviceModel: 'Fictional verification device',
    sourceRecordId: 'DEMO-RECORD-001',
    sourceFileName: 'synthetic_fixture.csv',
    sourceChecksum: List.filled(64, 'a').join(),
    importedAt: timestamp,
  );
}

EnvironmentalMeasurement measurement({
  String id = 'measurement-001',
  EnvironmentalMeasurementType type = EnvironmentalMeasurementType.temperature,
  EnvironmentalUnit unit = EnvironmentalUnit.celsius,
  double? value = 25,
  EnvironmentalQualityAssessment? quality,
  EnvironmentalProvenance? provenance,
  DateTime? measuredAt,
  DateTime? aggregationStartedAt,
  DateTime? aggregationEndedAt,
  Duration? timestampUncertainty,
  String? researchSessionId,
  double? originalValue,
  String? originalUnit,
}) {
  return EnvironmentalMeasurement(
    id: id,
    type: type,
    value: value,
    unit: unit,
    measuredAt: measuredAt ?? timestamp,
    createdAt: timestamp,
    quality: quality ??
        EnvironmentalQualityAssessment(
          status: EnvironmentalQualityStatus.valid,
        ),
    provenance: provenance ?? observedProvenance(),
    aggregationStartedAt: aggregationStartedAt,
    aggregationEndedAt: aggregationEndedAt,
    timestampUncertainty: timestampUncertainty,
    researchSessionId: researchSessionId,
    originalValue: originalValue,
    originalUnit: originalUnit,
  );
}

void verifyConversions() {
  stdout.writeln('\n=== UNIT CONVERSIONS ===');

  final cases = [
    (
      '77 F to 25 C',
      77.0,
      EnvironmentalUnit.fahrenheit,
      EnvironmentalUnit.celsius,
      25.0,
    ),
    (
      '298.15 K to 25 C',
      298.15,
      EnvironmentalUnit.kelvin,
      EnvironmentalUnit.celsius,
      25.0,
    ),
    (
      '-40 F to -40 C',
      -40.0,
      EnvironmentalUnit.fahrenheit,
      EnvironmentalUnit.celsius,
      -40.0,
    ),
    (
      '0 C to 32 F',
      0.0,
      EnvironmentalUnit.celsius,
      EnvironmentalUnit.fahrenheit,
      32.0,
    ),
    (
      '0 C to 273.15 K',
      0.0,
      EnvironmentalUnit.celsius,
      EnvironmentalUnit.kelvin,
      273.15,
    ),
    (
      '32 F to 273.15 K',
      32.0,
      EnvironmentalUnit.fahrenheit,
      EnvironmentalUnit.kelvin,
      273.15,
    ),
    (
      '101.325 kPa to 1013.25 hPa',
      101.325,
      EnvironmentalUnit.kilopascal,
      EnvironmentalUnit.hectopascal,
      1013.25,
    ),
    (
      '101325 Pa to 1013.25 hPa',
      101325.0,
      EnvironmentalUnit.pascal,
      EnvironmentalUnit.hectopascal,
      1013.25,
    ),
    (
      '1013.25 hPa to 101325 Pa',
      1013.25,
      EnvironmentalUnit.hectopascal,
      EnvironmentalUnit.pascal,
      101325.0,
    ),
    (
      '0.025 mg/m3 to 25 ug/m3',
      0.025,
      EnvironmentalUnit.milligramsPerCubicMeter,
      EnvironmentalUnit.microgramsPerCubicMeter,
      25.0,
    ),
    (
      '25 ug/m3 to 0.025 mg/m3',
      25.0,
      EnvironmentalUnit.microgramsPerCubicMeter,
      EnvironmentalUnit.milligramsPerCubicMeter,
      0.025,
    ),
    (
      '420000 ppb to 420 ppm',
      420000.0,
      EnvironmentalUnit.partsPerBillion,
      EnvironmentalUnit.partsPerMillion,
      420.0,
    ),
    (
      '0.05 ppm to 50 ppb',
      0.05,
      EnvironmentalUnit.partsPerMillion,
      EnvironmentalUnit.partsPerBillion,
      50.0,
    ),
  ];

  for (final item in cases) {
    check(item.$1, () {
      final result = converter.convert(
        value: item.$2,
        from: item.$3,
        to: item.$4,
      );

      return near(result.convertedValue, item.$5) &&
          result.originalValue == item.$2 &&
          result.originalUnit == item.$3 &&
          result.wasConverted;
    });
  }

  check('Identity conversion preserves value', () {
    final result = converter.convert(
      value: 25,
      from: EnvironmentalUnit.celsius,
      to: EnvironmentalUnit.celsius,
    );

    return result.isIdentity && result.convertedValue == 25;
  });

  check('dBA to dBC is unsupported', () {
    return !converter.canConvert(
      from: EnvironmentalUnit.decibelA,
      to: EnvironmentalUnit.decibelC,
    );
  });

  check('ppm to mass concentration is unsupported', () {
    return !converter.canConvert(
      from: EnvironmentalUnit.partsPerMillion,
      to: EnvironmentalUnit.microgramsPerCubicMeter,
    );
  });

  check('Temperature to pressure is rejected', () {
    return throwsError(() {
      converter.convert(
        value: 25,
        from: EnvironmentalUnit.celsius,
        to: EnvironmentalUnit.pascal,
      );
    });
  });

  check('Non-finite conversion is rejected', () {
    return throwsError(() {
      converter.convert(
        value: double.nan,
        from: EnvironmentalUnit.celsius,
        to: EnvironmentalUnit.fahrenheit,
      );
    });
  });

  check('Temperature preferred unit is Celsius', () {
    final result = converter.convertToPreferredUnit(
      type: EnvironmentalMeasurementType.temperature,
      value: 77,
      from: EnvironmentalUnit.fahrenheit,
    );

    return result.convertedUnit == EnvironmentalUnit.celsius &&
        near(result.convertedValue, 25);
  });
}

void verifyQualityAndProvenance() {
  stdout.writeln('\n=== QUALITY AND PROVENANCE ===');

  check('Valid quality passes basic screening', () {
    final quality = EnvironmentalQualityAssessment(
      status: EnvironmentalQualityStatus.valid,
    );

    return quality.passesBasicObservedDataScreening;
  });

  check('Unknown quality requires review', () {
    return EnvironmentalQualityAssessment.unknown().requiresReview;
  });

  check('Simulated quality is explicitly identified', () {
    final quality = EnvironmentalQualityAssessment.simulated();

    return quality.isSimulated && !quality.passesBasicObservedDataScreening;
  });

  check('Missing quality is explicitly identified', () {
    final quality = EnvironmentalQualityAssessment.missing();

    return quality.isMissing &&
        quality.hasFlag(
          EnvironmentalQualityFlag.missingValue,
        );
  });

  check('Valid quality cannot contain invalid-value flags', () {
    return throwsError(() {
      EnvironmentalQualityAssessment(
        status: EnvironmentalQualityStatus.valid,
        flags: [
          EnvironmentalQualityFlag.outsidePhysicalRange,
        ],
      );
    });
  });

  check('Quality JSON round trip preserves flags', () {
    final original = EnvironmentalQualityAssessment(
      status: EnvironmentalQualityStatus.suspect,
      flags: [
        EnvironmentalQualityFlag.clockDriftSuspected,
      ],
      vendorQualityCodes: ['DEMO-WARNING'],
      assessedAt: timestamp,
    );

    final restored = EnvironmentalQualityAssessment.fromJson(
      jsonRoundTrip(original.toJson()),
    );

    return restored.status == original.status &&
        restored.hasTimestampConcerns &&
        restored.vendorQualityCodes.contains(
          'DEMO-WARNING',
        ) &&
        restored.assessedAt == timestamp;
  });

  check('Imported data preserves original provider', () {
    final provenance = observedProvenance();

    return provenance.isImported &&
        provenance.isObserved &&
        provenance.providerType == EnvironmentalProviderType.ellona;
  });

  check('Synthetic provenance is explicitly identified', () {
    final provenance = EnvironmentalProvenance.simulated(
      deviceId: 'SIM-001',
    );

    return provenance.isSynthetic && !provenance.hasBasicObservedProvenance;
  });

  check('Simulated provider cannot claim observed origin', () {
    return throwsError(() {
      EnvironmentalProvenance(
        providerType: EnvironmentalProviderType.simulated,
        acquisitionMethod: EnvironmentalAcquisitionMethod.simulation,
        dataOrigin: EnvironmentalDataOrigin.observed,
      );
    });
  });

  check('Invalid checksum is rejected', () {
    return throwsError(() {
      EnvironmentalProvenance(
        providerType: EnvironmentalProviderType.ellona,
        acquisitionMethod: EnvironmentalAcquisitionMethod.csvImport,
        dataOrigin: EnvironmentalDataOrigin.observed,
        sourceChecksum: 'invalid-checksum',
      );
    });
  });

  check('Local source paths are rejected', () {
    return throwsError(() {
      EnvironmentalProvenance(
        providerType: EnvironmentalProviderType.ellona,
        acquisitionMethod: EnvironmentalAcquisitionMethod.csvImport,
        dataOrigin: EnvironmentalDataOrigin.observed,
        sourceFileName: '/private/demo.csv',
      );
    });
  });

  check('Source filename is excluded by default', () {
    return !observedProvenance().toJson().containsKey('sourceFileName');
  });

  check('Provenance JSON round trip preserves identity', () {
    final original = observedProvenance();

    final restored = EnvironmentalProvenance.fromJson(
      jsonRoundTrip(
        original.toJson(
          includeSourceFileName: true,
        ),
      ),
    );

    return restored.deviceId == original.deviceId &&
        restored.sourceChecksum == original.sourceChecksum &&
        restored.sourceFileName == original.sourceFileName &&
        restored.importedAt == timestamp &&
        restored.isObserved;
  });
}

void verifyMeasurements() {
  stdout.writeln('\n=== INDIVIDUAL MEASUREMENTS ===');

  check('Valid measurement preserves value and timestamp', () {
    final item = measurement();

    return item.value == 25 &&
        item.measuredAt == timestamp &&
        item.measuredAt.isUtc &&
        item.hasValue;
  });

  check('Temperature rejects acoustic units', () {
    return throwsError(() {
      measurement(
        unit: EnvironmentalUnit.decibelA,
      );
    });
  });

  check('NaN measurement is rejected', () {
    return throwsError(() {
      measurement(value: double.nan);
    });
  });

  check('Infinite measurement is rejected', () {
    return throwsError(() {
      measurement(value: double.infinity);
    });
  });

  check('Missing measurement retains null value', () {
    final item = EnvironmentalMeasurement.missing(
      id: 'missing-001',
      type: EnvironmentalMeasurementType.pm25,
      unit: EnvironmentalUnit.microgramsPerCubicMeter,
      measuredAt: timestamp,
      createdAt: timestamp,
      provenance: observedProvenance(),
    );

    return item.value == null && item.isMissing && !item.hasValue;
  });

  check('Valid quality cannot contain a null value', () {
    return throwsError(() {
      measurement(value: null);
    });
  });

  check('Synthetic provenance requires simulated quality flag', () {
    return throwsError(() {
      measurement(
        provenance: EnvironmentalProvenance.simulated(
          deviceId: 'SIM-001',
        ),
      );
    });
  });

  check('Synthetic measurement retains classification', () {
    final item = measurement(
      provenance: EnvironmentalProvenance.simulated(
        deviceId: 'SIM-001',
      ),
      quality: EnvironmentalQualityAssessment.simulated(),
    );

    return item.isSynthetic &&
        !item.isObserved &&
        !item.passesBasicObservedDataScreening;
  });

  check('Negative timestamp uncertainty is rejected', () {
    return throwsError(() {
      measurement(
        timestampUncertainty: const Duration(seconds: -1),
      );
    });
  });

  check('Incomplete aggregation interval is rejected', () {
    return throwsError(() {
      measurement(
        aggregationStartedAt: timestamp,
      );
    });
  });

  check('Aggregation duration is preserved', () {
    final item = measurement(
      type: EnvironmentalMeasurementType.equivalentSoundLevelAWeighted,
      unit: EnvironmentalUnit.decibelA,
      value: 55,
      aggregationStartedAt: timestamp.subtract(
        const Duration(seconds: 10),
      ),
      aggregationEndedAt: timestamp,
    );

    return item.hasAggregationInterval &&
        item.aggregationDuration == const Duration(seconds: 10);
  });

  check('Estimated CO2 cannot claim observed origin', () {
    return throwsError(() {
      measurement(
        type: EnvironmentalMeasurementType.equivalentCarbonDioxide,
        unit: EnvironmentalUnit.partsPerMillion,
        value: 600,
      );
    });
  });

  check('Measurement JSON round trip preserves data', () {
    final original = measurement(
      timestampUncertainty: const Duration(milliseconds: 50),
      researchSessionId: 'DEMO-SESSION',
    );

    final restored = EnvironmentalMeasurement.fromJson(
      jsonRoundTrip(original.toJson()),
    );

    return restored.id == original.id &&
        restored.value == original.value &&
        restored.type == original.type &&
        restored.unit == original.unit &&
        restored.measuredAt == original.measuredAt &&
        restored.timestampUncertainty == original.timestampUncertainty &&
        restored.researchSessionId == original.researchSessionId;
  });
}

void verifyPhysicalValidation() {
  stdout.writeln('\n=== PHYSICAL VALIDATION ===');

  final cases = [
    (
      '25 C passes',
      EnvironmentalMeasurementType.temperature,
      EnvironmentalUnit.celsius,
      25.0,
      true,
    ),
    (
      'Absolute zero Celsius boundary passes',
      EnvironmentalMeasurementType.temperature,
      EnvironmentalUnit.celsius,
      -273.15,
      true,
    ),
    (
      '-300 C fails',
      EnvironmentalMeasurementType.temperature,
      EnvironmentalUnit.celsius,
      -300.0,
      false,
    ),
    (
      '-500 F fails',
      EnvironmentalMeasurementType.temperature,
      EnvironmentalUnit.fahrenheit,
      -500.0,
      false,
    ),
    (
      'Negative Kelvin fails',
      EnvironmentalMeasurementType.temperature,
      EnvironmentalUnit.kelvin,
      -1.0,
      false,
    ),
    (
      '0 percent humidity passes',
      EnvironmentalMeasurementType.relativeHumidity,
      EnvironmentalUnit.percentRelativeHumidity,
      0.0,
      true,
    ),
    (
      '100 percent humidity passes',
      EnvironmentalMeasurementType.relativeHumidity,
      EnvironmentalUnit.percentRelativeHumidity,
      100.0,
      true,
    ),
    (
      '120 percent humidity fails',
      EnvironmentalMeasurementType.relativeHumidity,
      EnvironmentalUnit.percentRelativeHumidity,
      120.0,
      false,
    ),
    (
      'Negative humidity fails',
      EnvironmentalMeasurementType.relativeHumidity,
      EnvironmentalUnit.percentRelativeHumidity,
      -5.0,
      false,
    ),
    (
      'Zero pressure fails',
      EnvironmentalMeasurementType.atmosphericPressure,
      EnvironmentalUnit.hectopascal,
      0.0,
      false,
    ),
    (
      'Positive pressure passes',
      EnvironmentalMeasurementType.atmosphericPressure,
      EnvironmentalUnit.hectopascal,
      1013.25,
      true,
    ),
    (
      'Positive PM2.5 passes',
      EnvironmentalMeasurementType.pm25,
      EnvironmentalUnit.microgramsPerCubicMeter,
      15.0,
      true,
    ),
    (
      'Negative PM2.5 fails',
      EnvironmentalMeasurementType.pm25,
      EnvironmentalUnit.microgramsPerCubicMeter,
      -5.0,
      false,
    ),
    (
      '420 ppm CO2 passes',
      EnvironmentalMeasurementType.carbonDioxide,
      EnvironmentalUnit.partsPerMillion,
      420.0,
      true,
    ),
    (
      'Excessive mixing ratio fails',
      EnvironmentalMeasurementType.carbonDioxide,
      EnvironmentalUnit.partsPerMillion,
      1000001.0,
      false,
    ),
    (
      'Zero lux passes',
      EnvironmentalMeasurementType.lightIntensity,
      EnvironmentalUnit.lux,
      0.0,
      true,
    ),
    (
      'Negative lux fails',
      EnvironmentalMeasurementType.lightIntensity,
      EnvironmentalUnit.lux,
      -1.0,
      false,
    ),
  ];

  for (final item in cases) {
    check(item.$1, () {
      final result = validator.validate(
        measurement(
          type: item.$2,
          unit: item.$3,
          value: item.$4,
        ),
        validatedAt: timestamp,
      );

      return item.$5
          ? result.passed
          : result.failed &&
              result.flags.contains(
                EnvironmentalQualityFlag.outsidePhysicalRange,
              );
    });
  }

  check('Negative sound level is not automatically invalid', () {
    final result = validator.validate(
      measurement(
        type: EnvironmentalMeasurementType.soundLevelAWeighted,
        unit: EnvironmentalUnit.decibelA,
        value: -5,
      ),
    );

    return !result.hasErrors &&
        result.status == EnvironmentalValidationStatus.notEvaluated;
  });

  check('Missing acoustic interval is flagged', () {
    final result = validator.validate(
      measurement(
        type: EnvironmentalMeasurementType.equivalentSoundLevelAWeighted,
        unit: EnvironmentalUnit.decibelA,
        value: 55,
      ),
    );

    return result.flags.contains(
      EnvironmentalQualityFlag.aggregationIntervalUnknown,
    );
  });
}

void verifyNormalization() {
  stdout.writeln('\n=== NORMALIZATION ===');

  check('Fahrenheit measurement normalizes to Celsius', () {
    final original = measurement(
      value: 77,
      unit: EnvironmentalUnit.fahrenheit,
    );

    final result = normalizer.normalize(
      original,
      normalizedAt: timestamp,
    );

    return result.status == EnvironmentalNormalizationStatus.converted &&
        near(result.normalizedMeasurement.value!, 25) &&
        result.normalizedMeasurement.unit == EnvironmentalUnit.celsius &&
        original.value == 77 &&
        original.unit == EnvironmentalUnit.fahrenheit;
  });

  check('Normalization preserves original value and unit', () {
    final result = normalizer.normalize(
      measurement(
        value: 77,
        unit: EnvironmentalUnit.fahrenheit,
      ),
    );

    return result.normalizedMeasurement.originalValue == 77 &&
        result.normalizedMeasurement.originalUnit ==
            EnvironmentalUnit.fahrenheit.symbol &&
        result.normalizedMeasurement.quality.hasFlag(
          EnvironmentalQualityFlag.unitConverted,
        );
  });

  check('Normalization preserves identity and provenance', () {
    final original = measurement(
      value: 77,
      unit: EnvironmentalUnit.fahrenheit,
    );

    final result = normalizer.normalize(original);

    return result.normalizedMeasurement.id == original.id &&
        result.normalizedMeasurement.measuredAt == original.measuredAt &&
        identical(
          result.normalizedMeasurement.provenance,
          original.provenance,
        );
  });

  check('Preferred unit remains unchanged', () {
    final result = normalizer.normalize(measurement());

    return result.isUnchanged &&
        !result.wasConverted &&
        result.normalizedMeasurement.value == 25;
  });

  check('Unknown quality is never upgraded', () {
    final result = normalizer.normalize(
      measurement(
        quality: EnvironmentalQualityAssessment.unknown(),
      ),
    );

    return result.normalizedMeasurement.quality.status ==
        EnvironmentalQualityStatus.unknown;
  });

  check('Suspect quality is never upgraded', () {
    final result = normalizer.normalize(
      measurement(
        quality: EnvironmentalQualityAssessment(
          status: EnvironmentalQualityStatus.suspect,
        ),
      ),
    );

    return result.normalizedMeasurement.quality.status ==
        EnvironmentalQualityStatus.suspect;
  });

  check('Impossible humidity is retained but rejected', () {
    final result = normalizer.normalize(
      measurement(
        type: EnvironmentalMeasurementType.relativeHumidity,
        unit: EnvironmentalUnit.percentRelativeHumidity,
        value: 120,
      ),
    );

    return result.wasRejected &&
        result.normalizedMeasurement.isInvalid &&
        result.normalizedMeasurement.value == 120;
  });

  check('Previously invalid measurement remains invalid', () {
    final result = normalizer.normalize(
      measurement(
        quality: EnvironmentalQualityAssessment(
          status: EnvironmentalQualityStatus.invalid,
        ),
      ),
    );

    return result.wasRejected && result.normalizedMeasurement.isInvalid;
  });

  check('Missing value is skipped and preserved', () {
    final original = EnvironmentalMeasurement.missing(
      id: 'missing-002',
      type: EnvironmentalMeasurementType.temperature,
      unit: EnvironmentalUnit.celsius,
      measuredAt: timestamp,
      createdAt: timestamp,
      provenance: observedProvenance(),
    );

    final result = normalizer.normalize(original);

    return result.wasSkipped &&
        result.normalizedMeasurement.isMissing &&
        result.normalizedMeasurement.value == null;
  });

  check('Synthetic data remains synthetic after conversion', () {
    final original = measurement(
      value: 77,
      unit: EnvironmentalUnit.fahrenheit,
      quality: EnvironmentalQualityAssessment.simulated(),
      provenance: EnvironmentalProvenance.simulated(
        deviceId: 'SIM-001',
      ),
    );

    final result = normalizer.normalize(original);

    return result.wasConverted &&
        result.isSynthetic &&
        result.normalizedMeasurement.quality.isSimulated &&
        !result.normalizedMeasurement.passesBasicObservedDataScreening;
  });

  check('Repeated normalization preserves original value', () {
    final first = normalizer.normalize(
      measurement(
        value: 77,
        unit: EnvironmentalUnit.fahrenheit,
      ),
    );

    final second = normalizer.normalize(
      first.normalizedMeasurement,
    );

    return second.isUnchanged &&
        second.normalizedMeasurement.originalValue == 77 &&
        second.normalizedMeasurement.originalUnit ==
            EnvironmentalUnit.fahrenheit.symbol;
  });

  check('Normalization results serialize successfully', () {
    final result = normalizer.normalize(
      measurement(
        value: 77,
        unit: EnvironmentalUnit.fahrenheit,
      ),
    );

    final json = jsonRoundTrip(result.toJson());

    return json['status'] == 'converted' &&
        json['originalMeasurement']['value'] == 77 &&
        near(
          (json['normalizedMeasurement']['value'] as num).toDouble(),
          25,
        );
  });
}

void verifyBatches() {
  stdout.writeln('\n=== MEASUREMENT BATCHES ===');

  final first = measurement(
    id: 'batch-measurement-001',
  );

  final second = measurement(
    id: 'batch-measurement-002',
    type: EnvironmentalMeasurementType.relativeHumidity,
    unit: EnvironmentalUnit.percentRelativeHumidity,
    value: 60,
    measuredAt: timestamp.add(
      const Duration(seconds: 10),
    ),
  );

  final synthetic = measurement(
    id: 'batch-measurement-003',
    quality: EnvironmentalQualityAssessment.simulated(),
    provenance: EnvironmentalProvenance.simulated(
      deviceId: 'SIM-001',
    ),
  );

  final batch = EnvironmentalMeasurementBatch(
    id: 'DEMO-BATCH-001',
    measurements: [second, first, synthetic],
    createdAt: timestamp,
  );

  check('Batch preserves measurement count', () {
    return batch.measurementCount == 3;
  });

  check('Batch identifies unique measurement types', () {
    return batch.uniqueMeasurementTypeCount == 2;
  });

  check('Batch identifies unique devices', () {
    return batch.uniqueDeviceCount == 2;
  });

  check('Batch separates observed and synthetic data', () {
    return batch.observedMeasurements.length == 2 &&
        batch.syntheticMeasurements.length == 1 &&
        batch.summary.containsMixedOrigins;
  });

  check('Batch quality summary counts are correct', () {
    return batch.summary.totalMeasurements == 3 &&
        batch.summary.validCount == 2 &&
        batch.summary.syntheticCount == 1 &&
        batch.summary.observedCount == 2;
  });

  check('Batch percentage calculations are correct', () {
    return near(
      batch.summary.syntheticPercentage!,
      100 / 3,
    );
  });

  check('Duplicate measurement IDs are rejected', () {
    return throwsError(() {
      EnvironmentalMeasurementBatch(
        id: 'duplicate-batch',
        measurements: [first, first],
        createdAt: timestamp,
      );
    });
  });

  check('Batch filters measurements by type', () {
    return batch
            .measurementsForType(
              EnvironmentalMeasurementType.temperature,
            )
            .length ==
        2;
  });

  check('Batch filters measurements by device', () {
    return batch
            .measurementsForDevice(
              'SIM-001',
            )
            .length ==
        1;
  });

  check('Batch time filtering uses exclusive end', () {
    return batch
            .measurementsInRange(
              start: timestamp,
              end: timestamp.add(
                const Duration(seconds: 10),
              ),
            )
            .length ==
        2;
  });

  check('Batch chronological ordering is correct', () {
    return batch.chronologicalMeasurements.last.id == second.id;
  });

  check('Batch time span is correct', () {
    return batch.measurementTimeSpan == const Duration(seconds: 10);
  });

  check('Batch rejects mismatched research sessions', () {
    return throwsError(() {
      EnvironmentalMeasurementBatch(
        id: 'session-mismatch',
        measurements: [first],
        createdAt: timestamp,
        researchSessionId: 'OTHER-SESSION',
      );
    });
  });

  check('Batch rejects readings outside collection period', () {
    return throwsError(() {
      EnvironmentalMeasurementBatch(
        id: 'invalid-period',
        measurements: [second],
        createdAt: timestamp,
        collectionStartedAt: timestamp,
        collectionEndedAt: timestamp.add(
          const Duration(seconds: 5),
        ),
      );
    });
  });

  check('Batch JSON round trip preserves records', () {
    final restored = EnvironmentalMeasurementBatch.fromJson(
      jsonRoundTrip(batch.toJson()),
    );

    return restored.id == batch.id &&
        restored.measurementCount == 3 &&
        restored.summary.syntheticCount == 1 &&
        restored.summary.observedCount == 2;
  });

  check('Imported batch summaries are recalculated', () {
    final json = jsonRoundTrip(batch.toJson());

    json['summary']['totalMeasurements'] = 999999;

    final restored = EnvironmentalMeasurementBatch.fromJson(json);

    return restored.summary.totalMeasurements == 3;
  });

  check('Empty batch has no misleading percentages', () {
    final empty = EnvironmentalMeasurementBatch(
      id: 'empty-batch',
      measurements: [],
      createdAt: timestamp,
    );

    return empty.isEmpty &&
        empty.summary.validPercentage == null &&
        empty.summary.syntheticPercentage == null;
  });
}

void main() {
  stdout.writeln(
    'SoundScope Environmental Foundation Verification',
  );

  stdout.writeln(
    'All verification records are fictional fixtures.',
  );

  verifyConversions();
  verifyQualityAndProvenance();
  verifyMeasurements();
  verifyPhysicalValidation();
  verifyNormalization();
  verifyBatches();

  stdout.writeln('\n====================================');
  stdout.writeln('ENVIRONMENTAL VERIFICATION SUMMARY');
  stdout.writeln('====================================');
  stdout.writeln('Passed: $passed');
  stdout.writeln('Failed: $failed');
  stdout.writeln('Total:  ${passed + failed}');

  if (failed > 0) {
    stdout.writeln('\nVERIFICATION FAILED');
    exitCode = 1;
  } else {
    stdout.writeln('\nALL VERIFICATION CHECKS PASSED');
  }
}
