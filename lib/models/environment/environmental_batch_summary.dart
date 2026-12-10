import 'environmental_measurement.dart';
import 'environmental_measurement_type.dart';
import 'environmental_quality_status.dart';
import 'environmental_quality_flag.dart';

/// Descriptive quality summary for a collection
/// of environmental measurements.
///
/// Counts describing provenance and quality may overlap.
class EnvironmentalBatchSummary {
  final int totalMeasurements;

  final Map<EnvironmentalQualityStatus, int> statusCounts;

  final Map<EnvironmentalMeasurementType, int> typeCounts;

  final Map<EnvironmentalQualityFlag, int> flagCounts;

  final int observedCount;

  final int syntheticCount;

  final int estimatedCount;

  final int unavailableCount;

  final int reviewRequiredCount;

  final int basicScreeningPassedCount;

  EnvironmentalBatchSummary._({
    required this.totalMeasurements,
    required Map<EnvironmentalQualityStatus, int> statusCounts,
    required Map<EnvironmentalMeasurementType, int> typeCounts,
    required Map<EnvironmentalQualityFlag, int> flagCounts,
    required this.observedCount,
    required this.syntheticCount,
    required this.estimatedCount,
    required this.unavailableCount,
    required this.reviewRequiredCount,
    required this.basicScreeningPassedCount,
  })  : statusCounts = Map.unmodifiable(statusCounts),
        typeCounts = Map.unmodifiable(typeCounts),
        flagCounts = Map.unmodifiable(flagCounts);

  factory EnvironmentalBatchSummary.fromMeasurements(
    Iterable<EnvironmentalMeasurement> measurements,
  ) {
    final statusCounts = <EnvironmentalQualityStatus, int>{
      for (final status in EnvironmentalQualityStatus.values) status: 0,
    };

    final typeCounts = <EnvironmentalMeasurementType, int>{};

    final flagCounts = <EnvironmentalQualityFlag, int>{};

    var total = 0;
    var observed = 0;
    var synthetic = 0;
    var estimated = 0;
    var unavailable = 0;
    var reviewRequired = 0;
    var screeningPassed = 0;

    for (final measurement in measurements) {
      total++;

      statusCounts.update(
        measurement.quality.status,
        (count) => count + 1,
        ifAbsent: () => 1,
      );

      typeCounts.update(
        measurement.type,
        (count) => count + 1,
        ifAbsent: () => 1,
      );

      for (final flag in measurement.quality.flags) {
        flagCounts.update(
          flag,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }

      if (measurement.isObserved) {
        observed++;
      }

      if (measurement.isSynthetic) {
        synthetic++;
      }

      if (measurement.isEstimated) {
        estimated++;
      }

      if (!measurement.hasValue) {
        unavailable++;
      }

      if (measurement.requiresReview) {
        reviewRequired++;
      }

      if (measurement.passesBasicObservedDataScreening) {
        screeningPassed++;
      }
    }

    return EnvironmentalBatchSummary._(
      totalMeasurements: total,
      statusCounts: statusCounts,
      typeCounts: typeCounts,
      flagCounts: flagCounts,
      observedCount: observed,
      syntheticCount: synthetic,
      estimatedCount: estimated,
      unavailableCount: unavailable,
      reviewRequiredCount: reviewRequired,
      basicScreeningPassedCount: screeningPassed,
    );
  }

  bool get isEmpty => totalMeasurements == 0;

  bool get hasMeasurements => !isEmpty;

  int get validCount => countForStatus(EnvironmentalQualityStatus.valid);

  int get suspectCount => countForStatus(EnvironmentalQualityStatus.suspect);

  int get invalidCount => countForStatus(EnvironmentalQualityStatus.invalid);

  int get missingCount => countForStatus(EnvironmentalQualityStatus.missing);

  int get unknownQualityCount =>
      countForStatus(EnvironmentalQualityStatus.unknown);

  int get estimatedStatusCount =>
      countForStatus(EnvironmentalQualityStatus.estimated);

  int get availableValueCount => totalMeasurements - unavailableCount;

  int get uniqueMeasurementTypeCount => typeCounts.length;

  bool get containsSyntheticData => syntheticCount > 0;

  bool get containsObservedData => observedCount > 0;

  bool get containsMixedOrigins =>
      containsSyntheticData && containsObservedData;

  bool get isEntirelySynthetic =>
      hasMeasurements && syntheticCount == totalMeasurements;

  bool get hasQualityConcerns =>
      suspectCount > 0 ||
      invalidCount > 0 ||
      missingCount > 0 ||
      unknownQualityCount > 0 ||
      reviewRequiredCount > 0;

  int countForStatus(
    EnvironmentalQualityStatus status,
  ) {
    return statusCounts[status] ?? 0;
  }

  int countForType(
    EnvironmentalMeasurementType type,
  ) {
    return typeCounts[type] ?? 0;
  }

  int countForFlag(
    EnvironmentalQualityFlag flag,
  ) {
    return flagCounts[flag] ?? 0;
  }

  double? percentageForCount(int count) {
    if (count < 0 || count > totalMeasurements) {
      throw ArgumentError(
        'Count must be within the measurement total.',
      );
    }

    if (isEmpty) {
      return null;
    }

    return count / totalMeasurements * 100;
  }

  double? get validPercentage => percentageForCount(validCount);

  double? get missingPercentage => percentageForCount(missingCount);

  double? get syntheticPercentage => percentageForCount(syntheticCount);

  double? get observedPercentage => percentageForCount(observedCount);

  double? get valueAvailabilityPercentage =>
      percentageForCount(availableValueCount);

  double? get basicScreeningPassedPercentage =>
      percentageForCount(basicScreeningPassedCount);

  Map<String, Object?> toJson() {
    return {
      'totalMeasurements': totalMeasurements,
      'statusCounts': {
        for (final entry in statusCounts.entries) entry.key.name: entry.value,
      },
      'typeCounts': {
        for (final entry in typeCounts.entries) entry.key.name: entry.value,
      },
      'flagCounts': {
        for (final entry in flagCounts.entries) entry.key.name: entry.value,
      },
      'observedCount': observedCount,
      'syntheticCount': syntheticCount,
      'estimatedCount': estimatedCount,
      'unavailableCount': unavailableCount,
      'reviewRequiredCount': reviewRequiredCount,
      'basicScreeningPassedCount': basicScreeningPassedCount,
      'validPercentage': validPercentage,
      'missingPercentage': missingPercentage,
      'syntheticPercentage': syntheticPercentage,
      'observedPercentage': observedPercentage,
      'valueAvailabilityPercentage': valueAvailabilityPercentage,
      'basicScreeningPassedPercentage': basicScreeningPassedPercentage,
    };
  }
}
