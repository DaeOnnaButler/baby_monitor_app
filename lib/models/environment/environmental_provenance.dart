import 'environmental_provider_type.dart';
import 'environmental_acquisition_method.dart';
import 'environmental_data_origin.dart';

/// Describes the origin and acquisition history of an
/// environmental measurement.
///
/// Provenance is not proof of measurement accuracy,
/// participant consent, or scientific validity.
class EnvironmentalProvenance {
  static const int schemaVersion = 1;

  final EnvironmentalProviderType providerType;

  final EnvironmentalAcquisitionMethod acquisitionMethod;

  final EnvironmentalDataOrigin dataOrigin;

  final String? providerName;

  final String? deviceId;

  final String? deviceModel;

  final String? firmwareVersion;

  final String? sensorId;

  final String? originalMeasurementName;

  final String? originalMeasurementUnit;

  final String? sourceRecordId;

  final String? sourceDatasetId;

  final String? sourceFileName;

  final String? sourceChecksum;

  final String? importBatchId;

  final String? adapterVersion;

  final String? processingVersion;

  final String? processingDescription;

  final List<String> parentMeasurementIds;

  final DateTime? receivedAt;

  final DateTime? importedAt;

  final DateTime? processedAt;

  EnvironmentalProvenance({
    required this.providerType,
    required this.acquisitionMethod,
    required this.dataOrigin,
    String? providerName,
    String? deviceId,
    String? deviceModel,
    String? firmwareVersion,
    String? sensorId,
    String? originalMeasurementName,
    String? originalMeasurementUnit,
    String? sourceRecordId,
    String? sourceDatasetId,
    String? sourceFileName,
    String? sourceChecksum,
    String? importBatchId,
    String? adapterVersion,
    String? processingVersion,
    String? processingDescription,
    Iterable<String> parentMeasurementIds = const [],
    DateTime? receivedAt,
    DateTime? importedAt,
    DateTime? processedAt,
  })  : providerName = _optional(providerName),
        deviceId = _optional(deviceId),
        deviceModel = _optional(deviceModel),
        firmwareVersion = _optional(firmwareVersion),
        sensorId = _optional(sensorId),
        originalMeasurementName = _optional(originalMeasurementName),
        originalMeasurementUnit = _optional(originalMeasurementUnit),
        sourceRecordId = _optional(sourceRecordId),
        sourceDatasetId = _optional(sourceDatasetId),
        sourceFileName = _optional(sourceFileName),
        sourceChecksum = _optional(sourceChecksum)?.toLowerCase(),
        importBatchId = _optional(importBatchId),
        adapterVersion = _optional(adapterVersion),
        processingVersion = _optional(processingVersion),
        processingDescription = _optional(processingDescription),
        parentMeasurementIds = List.unmodifiable(parentMeasurementIds),
        receivedAt = receivedAt?.toUtc(),
        importedAt = importedAt?.toUtc(),
        processedAt = processedAt?.toUtc() {
    _validate();
  }

  factory EnvironmentalProvenance.unknown() {
    return EnvironmentalProvenance(
      providerType: EnvironmentalProviderType.unknown,
      acquisitionMethod: EnvironmentalAcquisitionMethod.unknown,
      dataOrigin: EnvironmentalDataOrigin.unknown,
    );
  }

  factory EnvironmentalProvenance.simulated({
    required String deviceId,
    String? sensorId,
    String? sourceRecordId,
    String? simulationVersion,
    DateTime? generatedAt,
  }) {
    return EnvironmentalProvenance(
      providerType: EnvironmentalProviderType.simulated,
      acquisitionMethod: EnvironmentalAcquisitionMethod.simulation,
      dataOrigin: EnvironmentalDataOrigin.synthetic,
      providerName: 'SoundScope simulated provider',
      deviceId: deviceId,
      sensorId: sensorId,
      sourceRecordId: sourceRecordId,
      processingVersion: simulationVersion,
      receivedAt: generatedAt,
    );
  }

  static String? _optional(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    return value.trim();
  }

  void _validate() {
    if (providerType.isSimulated && !dataOrigin.isSynthetic) {
      throw ArgumentError(
        'Simulated providers require synthetic data origin.',
      );
    }

    if (acquisitionMethod.isSimulation && !dataOrigin.isSynthetic) {
      throw ArgumentError(
        'Simulated acquisition requires synthetic data origin.',
      );
    }

    if (acquisitionMethod.isDerived && dataOrigin.isObserved) {
      throw ArgumentError(
        'Derived calculations cannot be classified '
        'as directly observed measurements.',
      );
    }

    if (sourceChecksum != null &&
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(
          sourceChecksum!,
        )) {
      throw ArgumentError(
        'Source checksum must be a valid SHA-256 checksum.',
      );
    }

    if (sourceFileName != null &&
        (sourceFileName!.contains('/') ||
            sourceFileName!.contains('\\') ||
            sourceFileName == '.' ||
            sourceFileName == '..')) {
      throw ArgumentError(
        'Source filename must not contain a local path.',
      );
    }

    final uniqueParents = <String>{};

    for (final id in parentMeasurementIds) {
      if (id.trim().isEmpty || id != id.trim()) {
        throw ArgumentError(
          'Parent measurement IDs must be non-empty '
          'and must not contain surrounding whitespace.',
        );
      }

      if (!uniqueParents.add(id)) {
        throw ArgumentError(
          'Parent measurement IDs must be unique.',
        );
      }
    }

    if (providerType == EnvironmentalProviderType.thirdParty &&
        providerName == null) {
      throw ArgumentError(
        'Third-party providers require a provider name.',
      );
    }
  }

  String get displayProviderName => providerName ?? providerType.label;

  bool get isSynthetic => dataOrigin.isSynthetic;

  bool get isObserved => dataOrigin.isObserved;

  bool get isDerived => dataOrigin.isDerived;

  bool get isImported => acquisitionMethod.isFileImport;

  bool get isExternal => providerType.isExternal;

  bool get hasDevice => deviceId != null;

  bool get hasSensor => sensorId != null;

  bool get hasSourceChecksum => sourceChecksum != null;

  bool get hasSourceRecord => sourceRecordId != null;

  bool get hasParentMeasurements => parentMeasurementIds.isNotEmpty;

  bool get hasProcessingHistory =>
      processingVersion != null ||
      processingDescription != null ||
      processedAt != null ||
      hasParentMeasurements;

  bool get hasUnknownProvenance =>
      providerType == EnvironmentalProviderType.unknown ||
      acquisitionMethod == EnvironmentalAcquisitionMethod.unknown ||
      dataOrigin == EnvironmentalDataOrigin.unknown;

  /// Preliminary provenance screening only.
  ///
  /// Does not establish research eligibility.
  bool get hasBasicObservedProvenance =>
      isObserved && !isSynthetic && !hasUnknownProvenance;

  Map<String, Object?> toJson({
    bool includeSourceFileName = false,
  }) {
    return {
      'schemaVersion': schemaVersion,
      'providerType': providerType.name,
      'acquisitionMethod': acquisitionMethod.name,
      'dataOrigin': dataOrigin.name,
      'providerName': providerName,
      'deviceId': deviceId,
      'deviceModel': deviceModel,
      'firmwareVersion': firmwareVersion,
      'sensorId': sensorId,
      'originalMeasurementName': originalMeasurementName,
      'originalMeasurementUnit': originalMeasurementUnit,
      'sourceRecordId': sourceRecordId,
      'sourceDatasetId': sourceDatasetId,
      if (includeSourceFileName) 'sourceFileName': sourceFileName,
      'sourceChecksum': sourceChecksum,
      'importBatchId': importBatchId,
      'adapterVersion': adapterVersion,
      'processingVersion': processingVersion,
      'processingDescription': processingDescription,
      'parentMeasurementIds': parentMeasurementIds,
      'receivedAt': receivedAt?.toIso8601String(),
      'importedAt': importedAt?.toIso8601String(),
      'processedAt': processedAt?.toIso8601String(),
    };
  }

  static DateTime? _parseTimestamp(
    Object? value,
    String field,
  ) {
    if (value == null) {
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

  factory EnvironmentalProvenance.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'Unsupported environmental provenance schema: '
        '${json['schemaVersion']}',
      );
    }

    final parentIds = json['parentMeasurementIds'] as List<dynamic>? ?? [];

    return EnvironmentalProvenance(
      providerType: EnvironmentalProviderTypeResolver.fromValue(
        json['providerType'] as String?,
      ),
      acquisitionMethod: EnvironmentalAcquisitionMethodResolver.fromValue(
        json['acquisitionMethod'] as String?,
      ),
      dataOrigin: EnvironmentalDataOriginResolver.fromValue(
        json['dataOrigin'] as String?,
      ),
      providerName: json['providerName'] as String?,
      deviceId: json['deviceId'] as String?,
      deviceModel: json['deviceModel'] as String?,
      firmwareVersion: json['firmwareVersion'] as String?,
      sensorId: json['sensorId'] as String?,
      originalMeasurementName: json['originalMeasurementName'] as String?,
      originalMeasurementUnit: json['originalMeasurementUnit'] as String?,
      sourceRecordId: json['sourceRecordId'] as String?,
      sourceDatasetId: json['sourceDatasetId'] as String?,
      sourceFileName: json['sourceFileName'] as String?,
      sourceChecksum: json['sourceChecksum'] as String?,
      importBatchId: json['importBatchId'] as String?,
      adapterVersion: json['adapterVersion'] as String?,
      processingVersion: json['processingVersion'] as String?,
      processingDescription: json['processingDescription'] as String?,
      parentMeasurementIds: parentIds.map((id) => id as String),
      receivedAt: _parseTimestamp(
        json['receivedAt'],
        'receivedAt',
      ),
      importedAt: _parseTimestamp(
        json['importedAt'],
        'importedAt',
      ),
      processedAt: _parseTimestamp(
        json['processedAt'],
        'processedAt',
      ),
    );
  }
}
