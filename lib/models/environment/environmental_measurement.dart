import 'environmental_measurement_type.dart';
import 'environmental_unit.dart';
import 'environmental_quality_assessment.dart';
import 'environmental_quality_status.dart';
import 'environmental_quality_flag.dart';
import 'environmental_provenance.dart';

/// An individual environmental measurement.
///
/// This model preserves measurement values, timing,
/// quality information, and source provenance.
///
/// It does not establish clinical validity or
/// authorization for research participation.
class EnvironmentalMeasurement {
  static const int schemaVersion = 1;

  final String id;

  final EnvironmentalMeasurementType type;

  final double? value;

  final EnvironmentalUnit unit;

  final DateTime measuredAt;

  final DateTime createdAt;

  final DateTime? aggregationStartedAt;

  final DateTime? aggregationEndedAt;

  final Duration? timestampUncertainty;

  final EnvironmentalQualityAssessment quality;

  final EnvironmentalProvenance provenance;

  final String? researchSessionId;

  final String? customMeasurementName;

  final String? customUnitLabel;

  final double? originalValue;

  final String? originalUnit;

  final String? originalTimestamp;

  EnvironmentalMeasurement({
    required String id,
    required this.type,
    required this.value,
    required this.unit,
    required DateTime measuredAt,
    required DateTime createdAt,
    required this.quality,
    required this.provenance,
    DateTime? aggregationStartedAt,
    DateTime? aggregationEndedAt,
    this.timestampUncertainty,
    String? researchSessionId,
    String? customMeasurementName,
    String? customUnitLabel,
    this.originalValue,
    String? originalUnit,
    String? originalTimestamp,
  })  : id = id.trim(),
        measuredAt = measuredAt.toUtc(),
        createdAt = createdAt.toUtc(),
        aggregationStartedAt = aggregationStartedAt?.toUtc(),
        aggregationEndedAt = aggregationEndedAt?.toUtc(),
        researchSessionId = _optional(researchSessionId),
        customMeasurementName = _optional(customMeasurementName),
        customUnitLabel = _optional(customUnitLabel),
        originalUnit = _optional(originalUnit),
        originalTimestamp = _optional(originalTimestamp) {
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
        'Measurement ID cannot be empty.',
      );
    }

    if (value != null && !value!.isFinite) {
      throw ArgumentError(
        'Measurement value must be finite.',
      );
    }

    if (originalValue != null && !originalValue!.isFinite) {
      throw ArgumentError(
        'Original measurement value must be finite.',
      );
    }

    if (value == null && !quality.isMissing && !quality.isInvalid) {
      throw ArgumentError(
        'Unavailable values require missing or invalid status.',
      );
    }

    if (value != null && quality.isMissing) {
      throw ArgumentError(
        'Missing measurements cannot contain a value.',
      );
    }

    if (!type.supportsUnit(unit)) {
      throw ArgumentError(
        '${type.label} does not support ${unit.symbol}.',
      );
    }

    if (type == EnvironmentalMeasurementType.custom &&
        customMeasurementName == null) {
      throw ArgumentError(
        'Custom measurements require a measurement name.',
      );
    }

    if (unit == EnvironmentalUnit.vendorSpecific && customUnitLabel == null) {
      throw ArgumentError(
        'Vendor-specific units require a unit label.',
      );
    }

    if ((aggregationStartedAt == null) != (aggregationEndedAt == null)) {
      throw ArgumentError(
        'Aggregation requires both start and end timestamps.',
      );
    }

    if (aggregationStartedAt != null && aggregationEndedAt != null) {
      if (!aggregationEndedAt!.isAfter(
        aggregationStartedAt!,
      )) {
        throw ArgumentError(
          'Aggregation end must follow aggregation start.',
        );
      }

      if (measuredAt.isBefore(aggregationStartedAt!) ||
          measuredAt.isAfter(aggregationEndedAt!)) {
        throw ArgumentError(
          'Measurement timestamp must fall within '
          'the aggregation interval.',
        );
      }
    }

    if (timestampUncertainty != null && timestampUncertainty!.isNegative) {
      throw ArgumentError(
        'Timestamp uncertainty cannot be negative.',
      );
    }

    if (provenance.isSynthetic != quality.isSimulated) {
      throw ArgumentError(
        'Synthetic provenance and simulated-data '
        'quality flags must agree.',
      );
    }

    if (type.isEstimatedIndicator && provenance.isObserved) {
      throw ArgumentError(
        'Estimated indicators cannot be classified '
        'as directly observed measurements.',
      );
    }

    if (provenance.isObserved && quality.isEstimated) {
      throw ArgumentError(
        'Observed provenance cannot describe '
        'an estimated measurement.',
      );
    }

    if (provenance.parentMeasurementIds.contains(id)) {
      throw ArgumentError(
        'A measurement cannot be its own parent.',
      );
    }

    if (originalValue != null && originalUnit == null) {
      throw ArgumentError(
        'Original values require their original unit.',
      );
    }

    if (quality.hasFlag(
          EnvironmentalQualityFlag.unitConverted,
        ) &&
        (originalValue == null || originalUnit == null)) {
      throw ArgumentError(
        'Converted measurements must preserve '
        'the original value and unit.',
      );
    }
  }

  String get displayName => customMeasurementName ?? type.label;

  String get displayUnit => customUnitLabel ?? unit.symbol;

  String get displayValue {
    if (value == null) {
      return 'Unavailable';
    }

    return '${value!.toStringAsFixed(2)} $displayUnit';
  }

  bool get hasValue => value != null;

  bool get isMissing => quality.isMissing;

  bool get isInvalid => quality.isInvalid;

  bool get isSynthetic => provenance.isSynthetic || quality.isSimulated;

  bool get isEstimated =>
      type.isEstimatedIndicator || provenance.isDerived || quality.isEstimated;

  bool get isObserved => provenance.isObserved && !isSynthetic && !isEstimated;

  bool get isAcoustic => type.isAcoustic;

  bool get isParticulate => type.isParticulate;

  bool get isChemical => type.isChemical;

  bool get hasResearchSession => researchSessionId != null;

  bool get hasAggregationInterval =>
      aggregationStartedAt != null && aggregationEndedAt != null;

  Duration? get aggregationDuration {
    if (!hasAggregationInterval) {
      return null;
    }

    return aggregationEndedAt!.difference(
      aggregationStartedAt!,
    );
  }

  bool get hasTimestampUncertainty => timestampUncertainty != null;

  bool get hasOriginalValue => originalValue != null;

  bool get hasOriginalTimestamp => originalTimestamp != null;

  bool get usesPreferredUnit => unit == type.preferredUnit;

  bool get requiresReview =>
      quality.requiresReview ||
      provenance.hasUnknownProvenance ||
      type == EnvironmentalMeasurementType.unknown ||
      unit == EnvironmentalUnit.unknown ||
      (type.requiresAggregationInterval && !hasAggregationInterval);

  /// Conservative preliminary screening.
  ///
  /// Passing this screening does not establish
  /// consent, calibration, or research eligibility.
  bool get passesBasicObservedDataScreening =>
      hasValue &&
      isObserved &&
      quality.passesBasicObservedDataScreening &&
      provenance.hasBasicObservedProvenance &&
      !requiresReview;

  Map<String, Object?> toJson({
    bool includeSourceFileName = false,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'id': id,
      'type': type.name,
      'value': value,
      'unit': unit.name,
      'measuredAt': measuredAt.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'aggregationStartedAt': aggregationStartedAt?.toIso8601String(),
      'aggregationEndedAt': aggregationEndedAt?.toIso8601String(),
      'timestampUncertaintyMicroseconds': timestampUncertainty?.inMicroseconds,
      'quality': quality.toJson(),
      'provenance': provenance.toJson(
        includeSourceFileName: includeSourceFileName,
      ),
      'researchSessionId': researchSessionId,
      'customMeasurementName': customMeasurementName,
      'customUnitLabel': customUnitLabel,
      'originalValue': originalValue,
      'originalUnit': originalUnit,
      'originalTimestamp': originalTimestamp,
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

  factory EnvironmentalMeasurement.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported environmental measurement schema: '
        '${json['schemaVersion']}',
      );
    }

    final uncertainty = json['timestampUncertaintyMicroseconds'] as int?;

    return EnvironmentalMeasurement(
      id: json['id'] as String,
      type: EnvironmentalMeasurementTypeResolver.fromValue(
        json['type'] as String?,
      ),
      value: (json['value'] as num?)?.toDouble(),
      unit: EnvironmentalUnitResolver.fromValue(
        json['unit'] as String?,
      ),
      measuredAt: _parseTimestamp(
        json['measuredAt'],
        'measuredAt',
        required: true,
      )!,
      createdAt: _parseTimestamp(
        json['createdAt'],
        'createdAt',
        required: true,
      )!,
      aggregationStartedAt: _parseTimestamp(
        json['aggregationStartedAt'],
        'aggregationStartedAt',
      ),
      aggregationEndedAt: _parseTimestamp(
        json['aggregationEndedAt'],
        'aggregationEndedAt',
      ),
      timestampUncertainty:
          uncertainty == null ? null : Duration(microseconds: uncertainty),
      quality: EnvironmentalQualityAssessment.fromJson(
        Map<String, dynamic>.from(
          json['quality'] as Map,
        ),
      ),
      provenance: EnvironmentalProvenance.fromJson(
        Map<String, dynamic>.from(
          json['provenance'] as Map,
        ),
      ),
      researchSessionId: json['researchSessionId'] as String?,
      customMeasurementName: json['customMeasurementName'] as String?,
      customUnitLabel: json['customUnitLabel'] as String?,
      originalValue: (json['originalValue'] as num?)?.toDouble(),
      originalUnit: json['originalUnit'] as String?,
      originalTimestamp: json['originalTimestamp'] as String?,
    );
  }

  /// Creates an explicitly unavailable measurement.
  ///
  /// Synthetic provenance remains synthetic even
  /// when a simulated sensor reading is missing.
  factory EnvironmentalMeasurement.missing({
    required String id,
    required EnvironmentalMeasurementType type,
    required EnvironmentalUnit unit,
    required DateTime measuredAt,
    required DateTime createdAt,
    required EnvironmentalProvenance provenance,
    String? researchSessionId,
    String? notes,
    String? customMeasurementName,
    String? customUnitLabel,
  }) {
    return EnvironmentalMeasurement(
      id: id,
      type: type,
      value: null,
      unit: unit,
      measuredAt: measuredAt,
      createdAt: createdAt,
      provenance: provenance,
      researchSessionId: researchSessionId,
      customMeasurementName: customMeasurementName,
      customUnitLabel: customUnitLabel,
      quality: EnvironmentalQualityAssessment(
        status: EnvironmentalQualityStatus.missing,
        flags: [
          EnvironmentalQualityFlag.missingValue,
          if (provenance.isSynthetic) EnvironmentalQualityFlag.simulatedData,
        ],
        notes: notes,
      ),
    );
  }
}
