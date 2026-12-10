import 'environmental_quality_flag.dart';
import 'environmental_quality_status.dart';

/// Describes the quality of an environmental measurement.
///
/// Quality assessments preserve vendor-reported indicators
/// separately from SoundScope validation results.
class EnvironmentalQualityAssessment {
  static const int schemaVersion = 1;

  final EnvironmentalQualityStatus status;

  final Set<EnvironmentalQualityFlag> flags;

  final List<String> vendorQualityCodes;

  final String? notes;

  final String? validationVersion;

  final DateTime? assessedAt;

  EnvironmentalQualityAssessment({
    this.status = EnvironmentalQualityStatus.unknown,
    Iterable<EnvironmentalQualityFlag> flags = const [],
    Iterable<String> vendorQualityCodes = const [],
    String? notes,
    String? validationVersion,
    DateTime? assessedAt,
  })  : flags = Set.unmodifiable(flags),
        vendorQualityCodes = List.unmodifiable(
          vendorQualityCodes,
        ),
        notes = _normalizeOptionalString(notes),
        validationVersion = _normalizeOptionalString(
          validationVersion,
        ),
        assessedAt = assessedAt?.toUtc() {
    _validate();
  }

  factory EnvironmentalQualityAssessment.unknown() {
    return EnvironmentalQualityAssessment();
  }

  factory EnvironmentalQualityAssessment.simulated() {
    return EnvironmentalQualityAssessment(
      status: EnvironmentalQualityStatus.unknown,
      flags: [
        EnvironmentalQualityFlag.simulatedData,
      ],
    );
  }

  factory EnvironmentalQualityAssessment.missing({
    String? notes,
  }) {
    return EnvironmentalQualityAssessment(
      status: EnvironmentalQualityStatus.missing,
      flags: [
        EnvironmentalQualityFlag.missingValue,
      ],
      notes: notes,
    );
  }

  static String? _normalizeOptionalString(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    return value.trim();
  }

  void _validate() {
    for (final code in vendorQualityCodes) {
      if (code.trim().isEmpty) {
        throw ArgumentError(
          'Vendor quality codes cannot be empty.',
        );
      }
    }

    if (status == EnvironmentalQualityStatus.valid &&
        flags.any(
          (flag) => flag.indicatesInvalidValue,
        )) {
      throw ArgumentError(
        'A valid measurement cannot contain '
        'an invalid-value flag.',
      );
    }

    if (status != EnvironmentalQualityStatus.missing &&
        flags.contains(
          EnvironmentalQualityFlag.missingValue,
        )) {
      throw ArgumentError(
        'Missing-value flags require missing status.',
      );
    }
  }

  bool get hasFlags => flags.isNotEmpty;

  int get flagCount => flags.length;

  bool get hasVendorQualityCodes => vendorQualityCodes.isNotEmpty;

  bool get isSimulated => flags.contains(
        EnvironmentalQualityFlag.simulatedData,
      );

  bool get isEstimated =>
      status.isEstimated ||
      flags.any(
        (flag) => flag.indicatesDerivedValue,
      );

  bool get isMissing => status.isMissing;

  bool get isInvalid => status.isInvalid;

  bool get hasTimestampConcerns => flags.any(
        (flag) => flag.indicatesTimestampConcern,
      );

  bool get hasCalibrationConcerns => flags.any(
        (flag) => flag.indicatesCalibrationConcern,
      );

  bool get hasSensorConcerns => flags.any(
        (flag) => flag.indicatesSensorConcern,
      );

  bool get hasInvalidValueFlags => flags.any(
        (flag) => flag.indicatesInvalidValue,
      );

  bool get requiresReview =>
      status.requiresReview ||
      hasTimestampConcerns ||
      hasCalibrationConcerns ||
      hasSensorConcerns ||
      hasInvalidValueFlags ||
      flags.contains(
        EnvironmentalQualityFlag.vendorQualityWarning,
      ) ||
      flags.contains(
        EnvironmentalQualityFlag.vendorQualityError,
      ) ||
      flags.contains(
        EnvironmentalQualityFlag.unknownVendorFlag,
      );

  /// Preliminary screening only.
  ///
  /// Study-specific inclusion criteria, provenance,
  /// consent, and scientific validation remain necessary.
  bool get passesBasicObservedDataScreening =>
      status.isValid &&
      !isSimulated &&
      !isEstimated &&
      !requiresReview &&
      !hasFlags;

  bool hasFlag(EnvironmentalQualityFlag flag) {
    return flags.contains(flag);
  }

  EnvironmentalQualityAssessment copyWith({
    EnvironmentalQualityStatus? status,
    Iterable<EnvironmentalQualityFlag>? flags,
    Iterable<String>? vendorQualityCodes,
    String? notes,
    String? validationVersion,
    DateTime? assessedAt,
    bool clearNotes = false,
    bool clearValidationVersion = false,
    bool clearAssessedAt = false,
  }) {
    return EnvironmentalQualityAssessment(
      status: status ?? this.status,
      flags: flags ?? this.flags,
      vendorQualityCodes: vendorQualityCodes ?? this.vendorQualityCodes,
      notes: clearNotes ? null : notes ?? this.notes,
      validationVersion: clearValidationVersion
          ? null
          : validationVersion ?? this.validationVersion,
      assessedAt: clearAssessedAt ? null : assessedAt ?? this.assessedAt,
    );
  }

  Map<String, Object?> toJson() {
    final flagNames = flags.map((flag) => flag.name).toList()..sort();

    return {
      'schemaVersion': schemaVersion,
      'status': status.name,
      'flags': flagNames,
      'vendorQualityCodes': vendorQualityCodes,
      'notes': notes,
      'validationVersion': validationVersion,
      'assessedAt': assessedAt?.toIso8601String(),
    };
  }

  factory EnvironmentalQualityAssessment.fromJson(
    Map<String, dynamic> json,
  ) {
    final version = json['schemaVersion'];

    if (version != schemaVersion) {
      throw FormatException(
        'Unsupported quality assessment schema: $version',
      );
    }

    final rawFlags = json['flags'] as List<dynamic>? ?? [];

    final rawVendorCodes = json['vendorQualityCodes'] as List<dynamic>? ?? [];

    final parsedFlags = <EnvironmentalQualityFlag>{};

    final vendorCodes = rawVendorCodes.map((code) => code as String).toList();

    for (final rawFlag in rawFlags) {
      final value = rawFlag as String;

      final flag = EnvironmentalQualityFlagResolver.fromValue(
        value,
      );

      if (flag == null) {
        parsedFlags.add(
          EnvironmentalQualityFlag.unknownVendorFlag,
        );

        vendorCodes.add(
          'unrecognizedQualityFlag:$value',
        );
      } else {
        parsedFlags.add(flag);
      }
    }

    final rawAssessedAt = json['assessedAt'] as String?;

    DateTime? parsedAssessedAt;

    if (rawAssessedAt != null) {
      parsedAssessedAt = DateTime.parse(rawAssessedAt);

      if (!parsedAssessedAt.isUtc) {
        throw const FormatException(
          'Assessment timestamp requires a timezone.',
        );
      }
    }

    return EnvironmentalQualityAssessment(
      status: EnvironmentalQualityStatusResolver.fromValue(
        json['status'] as String?,
      ),
      flags: parsedFlags,
      vendorQualityCodes: vendorCodes,
      notes: json['notes'] as String?,
      validationVersion: json['validationVersion'] as String?,
      assessedAt: parsedAssessedAt,
    );
  }
}
