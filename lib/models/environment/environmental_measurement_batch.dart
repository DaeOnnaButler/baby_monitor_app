import 'environmental_measurement.dart';
import 'environmental_measurement_type.dart';
import 'environmental_category.dart';
import 'environmental_provider_type.dart';
import 'environmental_quality_status.dart';
import 'environmental_batch_summary.dart';

/// Immutable collection of environmental measurements.
///
/// A batch is a transport and organization container,
/// not evidence of research consent or eligibility.
class EnvironmentalMeasurementBatch {
  static const int schemaVersion = 1;

  final String id;

  final List<EnvironmentalMeasurement> measurements;

  final DateTime createdAt;

  final DateTime? collectionStartedAt;

  final DateTime? collectionEndedAt;

  final String? researchSessionId;

  final String? sourceBatchId;

  final String? description;

  late final EnvironmentalBatchSummary summary =
      EnvironmentalBatchSummary.fromMeasurements(
    measurements,
  );

  EnvironmentalMeasurementBatch({
    required String id,
    required Iterable<EnvironmentalMeasurement> measurements,
    required DateTime createdAt,
    DateTime? collectionStartedAt,
    DateTime? collectionEndedAt,
    String? researchSessionId,
    String? sourceBatchId,
    String? description,
  })  : id = id.trim(),
        measurements = List.unmodifiable(measurements),
        createdAt = createdAt.toUtc(),
        collectionStartedAt = collectionStartedAt?.toUtc(),
        collectionEndedAt = collectionEndedAt?.toUtc(),
        researchSessionId = _optional(researchSessionId),
        sourceBatchId = _optional(sourceBatchId),
        description = _optional(description) {
    _validate();
  }

  static String? _optional(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    return value.trim();
  }

  void _validate() {
    if (id.isEmpty) {
      throw ArgumentError(
        'Batch ID cannot be empty.',
      );
    }

    if ((collectionStartedAt == null) != (collectionEndedAt == null)) {
      throw ArgumentError(
        'Collection period requires both timestamps.',
      );
    }

    if (collectionStartedAt != null &&
        collectionEndedAt!.isBefore(
          collectionStartedAt!,
        )) {
      throw ArgumentError(
        'Collection end cannot precede collection start.',
      );
    }

    final measurementIds = <String>{};

    for (final measurement in measurements) {
      if (!measurementIds.add(measurement.id)) {
        throw ArgumentError(
          'Duplicate measurement ID: ${measurement.id}',
        );
      }

      if (researchSessionId != null &&
          measurement.researchSessionId != researchSessionId) {
        throw ArgumentError(
          'Measurement ${measurement.id} does not '
          'belong to the batch research session.',
        );
      }

      if (collectionStartedAt != null) {
        final start =
            measurement.aggregationStartedAt ?? measurement.measuredAt;

        final end = measurement.aggregationEndedAt ?? measurement.measuredAt;

        if (start.isBefore(collectionStartedAt!) ||
            end.isAfter(collectionEndedAt!)) {
          throw ArgumentError(
            'Measurement ${measurement.id} falls '
            'outside the batch collection period.',
          );
        }
      }
    }
  }

  int get measurementCount => measurements.length;

  bool get isEmpty => measurements.isEmpty;

  bool get hasMeasurements => measurements.isNotEmpty;

  bool get hasResearchSession => researchSessionId != null;

  bool get hasCollectionPeriod =>
      collectionStartedAt != null && collectionEndedAt != null;

  bool get containsSyntheticData => summary.containsSyntheticData;

  bool get containsObservedData => summary.containsObservedData;

  bool get isEntirelySynthetic => summary.isEntirelySynthetic;

  Set<String> get deviceIds {
    return Set.unmodifiable(
      measurements.map((item) => item.provenance.deviceId).whereType<String>(),
    );
  }

  Set<String> get researchSessionIds {
    return Set.unmodifiable(
      measurements.map((item) => item.researchSessionId).whereType<String>(),
    );
  }

  Set<EnvironmentalMeasurementType> get measurementTypes {
    return Set.unmodifiable(
      measurements.map((item) => item.type),
    );
  }

  Set<EnvironmentalProviderType> get providerTypes {
    return Set.unmodifiable(
      measurements.map(
        (item) => item.provenance.providerType,
      ),
    );
  }

  int get uniqueDeviceCount => deviceIds.length;

  int get uniqueMeasurementTypeCount => measurementTypes.length;

  int get uniqueProviderCount => providerTypes.length;

  DateTime? get earliestMeasurementAt {
    if (isEmpty) {
      return null;
    }

    var earliest = measurements.first.measuredAt;

    for (final measurement in measurements) {
      if (measurement.measuredAt.isBefore(earliest)) {
        earliest = measurement.measuredAt;
      }
    }

    return earliest;
  }

  DateTime? get latestMeasurementAt {
    if (isEmpty) {
      return null;
    }

    var latest = measurements.first.measuredAt;

    for (final measurement in measurements) {
      if (measurement.measuredAt.isAfter(latest)) {
        latest = measurement.measuredAt;
      }
    }

    return latest;
  }

  Duration? get measurementTimeSpan {
    final earliest = earliestMeasurementAt;
    final latest = latestMeasurementAt;

    if (earliest == null || latest == null) {
      return null;
    }

    return latest.difference(earliest);
  }

  Duration? get collectionDuration {
    if (!hasCollectionPeriod) {
      return null;
    }

    return collectionEndedAt!.difference(
      collectionStartedAt!,
    );
  }

  EnvironmentalMeasurement? getMeasurementById(
    String measurementId,
  ) {
    for (final measurement in measurements) {
      if (measurement.id == measurementId) {
        return measurement;
      }
    }

    return null;
  }

  List<EnvironmentalMeasurement> measurementsForType(
    EnvironmentalMeasurementType type,
  ) {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.type == type,
      ),
    );
  }

  List<EnvironmentalMeasurement> measurementsForCategory(
    EnvironmentalCategory category,
  ) {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.type.category == category,
      ),
    );
  }

  List<EnvironmentalMeasurement> measurementsForDevice(
    String deviceId,
  ) {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.provenance.deviceId == deviceId,
      ),
    );
  }

  List<EnvironmentalMeasurement> measurementsForProvider(
    EnvironmentalProviderType provider,
  ) {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.provenance.providerType == provider,
      ),
    );
  }

  List<EnvironmentalMeasurement> measurementsForStatus(
    EnvironmentalQualityStatus status,
  ) {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.quality.status == status,
      ),
    );
  }

  /// Returns measurements within [start, end).
  ///
  /// Uses measurement timestamps rather than
  /// aggregation interval overlap.
  List<EnvironmentalMeasurement> measurementsInRange({
    required DateTime start,
    required DateTime end,
  }) {
    final utcStart = start.toUtc();
    final utcEnd = end.toUtc();

    if (!utcEnd.isAfter(utcStart)) {
      throw ArgumentError(
        'Range end must follow range start.',
      );
    }

    return List.unmodifiable(
      measurements.where(
        (measurement) =>
            !measurement.measuredAt.isBefore(utcStart) &&
            measurement.measuredAt.isBefore(utcEnd),
      ),
    );
  }

  List<EnvironmentalMeasurement> get syntheticMeasurements {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.isSynthetic,
      ),
    );
  }

  List<EnvironmentalMeasurement> get observedMeasurements {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.isObserved,
      ),
    );
  }

  List<EnvironmentalMeasurement> get reviewRequiredMeasurements {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.requiresReview,
      ),
    );
  }

  List<EnvironmentalMeasurement> get basicScreeningPassedMeasurements {
    return List.unmodifiable(
      measurements.where(
        (measurement) => measurement.passesBasicObservedDataScreening,
      ),
    );
  }

  List<EnvironmentalMeasurement> get chronologicalMeasurements {
    final sorted = List<EnvironmentalMeasurement>.of(measurements);

    sorted.sort((first, second) {
      final timeComparison = first.measuredAt.compareTo(
        second.measuredAt,
      );

      if (timeComparison != 0) {
        return timeComparison;
      }

      return first.id.compareTo(second.id);
    });

    return List.unmodifiable(sorted);
  }

  Map<String, Object?> toJson({
    bool includeSourceFileName = false,
    bool includeSummary = true,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'collectionStartedAt': collectionStartedAt?.toIso8601String(),
      'collectionEndedAt': collectionEndedAt?.toIso8601String(),
      'researchSessionId': researchSessionId,
      'sourceBatchId': sourceBatchId,
      'description': description,
      'measurements': measurements
          .map(
            (measurement) => measurement.toJson(
              includeSourceFileName: includeSourceFileName,
            ),
          )
          .toList(),
      if (includeSummary) 'summary': summary.toJson(),
    };
  }

  static DateTime? _parseTimestamp(
    Object? value,
    String field, {
    bool required = false,
  }) {
    if (value == null) {
      if (required) {
        throw FormatException(
          '$field is required.',
        );
      }

      return null;
    }

    if (value is! String) {
      throw FormatException(
        '$field must be an ISO-8601 timestamp.',
      );
    }

    final parsed = DateTime.parse(value);

    if (!parsed.isUtc) {
      throw FormatException(
        '$field requires an explicit timezone.',
      );
    }

    return parsed.toUtc();
  }

  factory EnvironmentalMeasurementBatch.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported environmental batch schema: '
        '${json['schemaVersion']}',
      );
    }

    final rawMeasurements = json['measurements'] as List<dynamic>;

    return EnvironmentalMeasurementBatch(
      id: json['id'] as String,
      createdAt: _parseTimestamp(
        json['createdAt'],
        'createdAt',
        required: true,
      )!,
      collectionStartedAt: _parseTimestamp(
        json['collectionStartedAt'],
        'collectionStartedAt',
      ),
      collectionEndedAt: _parseTimestamp(
        json['collectionEndedAt'],
        'collectionEndedAt',
      ),
      researchSessionId: json['researchSessionId'] as String?,
      sourceBatchId: json['sourceBatchId'] as String?,
      description: json['description'] as String?,
      measurements: rawMeasurements.map(
        (item) => EnvironmentalMeasurement.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
      ),
    );
  }
}
