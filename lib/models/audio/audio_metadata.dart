import 'audio_format.dart';
import 'audio_capture_end_reason.dart';
import 'audio_inspection_status.dart';
import 'audio_source.dart';

class AudioMetadata {
  final AudioSource source;

  final String? originalFileName;
  final AudioFormat detectedFormat;
  final String? codec;

  final int? sampleRate;
  final int? numChannels;
  final int? bitsPerSample;
  final int? bitRate;
  final int? fileSizeBytes;

  final Duration? duration;

  final String? deviceName;

  final DateTime? acquiredAt;
  final DateTime? importedAt;
  final DateTime? inspectedAt;

  final AudioInspectionStatus inspectionStatus;
  final DateTime? inspectionAttemptedAt;
  final String? inspectionMessage;

  final AudioCaptureEndReason captureEndReason;
  final DateTime? captureEndedAt;
  final DateTime? interruptionDetectedAt;
  final bool? wasRecovered;
  final String? captureWarning;

  final String? sha256Checksum;

  final Map<String, Object?>? requestedSettings;

  AudioMetadata({
    this.source = AudioSource.unknown,
    this.originalFileName,
    this.detectedFormat = AudioFormat.unknown,
    this.codec,
    this.sampleRate,
    this.numChannels,
    this.bitsPerSample,
    this.bitRate,
    this.fileSizeBytes,
    this.duration,
    this.deviceName,
    this.acquiredAt,
    this.importedAt,
    this.inspectedAt,
    AudioInspectionStatus? inspectionStatus,
    DateTime? inspectionAttemptedAt,
    this.inspectionMessage,
    this.captureEndReason = AudioCaptureEndReason.unknown,
    this.captureEndedAt,
    this.interruptionDetectedAt,
    this.wasRecovered,
    this.captureWarning,
    this.sha256Checksum,
    Map<String, Object?>? requestedSettings,
  })  : inspectionStatus = inspectionStatus ??
            (inspectedAt != null
                ? AudioInspectionStatus.inspected
                : AudioInspectionStatus.notInspected),
        inspectionAttemptedAt = inspectionAttemptedAt ?? inspectedAt,
        requestedSettings = requestedSettings == null
            ? null
            : Map<String, Object?>.unmodifiable(
                requestedSettings,
              ) {
    _validatePositive(sampleRate, 'sampleRate');
    _validatePositive(numChannels, 'numChannels');
    _validatePositive(bitsPerSample, 'bitsPerSample');
    _validatePositive(bitRate, 'bitRate');

    if (fileSizeBytes != null && fileSizeBytes! < 0) {
      throw ArgumentError.value(
        fileSizeBytes,
        'fileSizeBytes',
        'File size cannot be negative.',
      );
    }

    if (duration != null && duration!.isNegative) {
      throw ArgumentError.value(
        duration,
        'duration',
        'Duration cannot be negative.',
      );
    }

    if (sha256Checksum != null &&
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(sha256Checksum!)) {
      throw ArgumentError.value(
        sha256Checksum,
        'sha256Checksum',
        'Expected a valid SHA-256 hexadecimal checksum.',
      );
    }

    if (this.requestedSettings != null) {
      for (final value in this.requestedSettings!.values) {
        if (value != null &&
            value is! String &&
            value is! bool &&
            value is! num) {
          throw ArgumentError(
            'Requested settings must contain scalar values.',
          );
        }

        if (value is double && !value.isFinite) {
          throw ArgumentError(
            'Requested settings must contain finite numbers.',
          );
        }
      }
    }
  }

  static void _validatePositive(
    int? value,
    String field,
  ) {
    if (value != null && value <= 0) {
      throw ArgumentError.value(
        value,
        field,
        'Value must be positive.',
      );
    }
  }

  bool get hasKnownFormat => detectedFormat != AudioFormat.unknown;

  bool get hasKnownSource => source != AudioSource.unknown;

  bool get hasTechnicalProperties =>
      sampleRate != null ||
      numChannels != null ||
      bitsPerSample != null ||
      bitRate != null ||
      codec != null;

  bool get hasIntegrityChecksum => sha256Checksum != null;

  bool get hasKnownCaptureOutcome => captureEndReason.hasKnownOutcome;

  bool get wasInterrupted =>
      captureEndReason.wasInterrupted || interruptionDetectedAt != null;

  bool get hasCaptureWarning =>
      captureWarning != null && captureWarning!.trim().isNotEmpty;

  bool get requiresCaptureReview =>
      captureEndReason.requiresReview ||
      wasInterrupted ||
      wasRecovered == true ||
      hasCaptureWarning;

  bool get endedNormally =>
      captureEndReason.endedNormally && !requiresCaptureReview;

  bool get hasBeenInspected => inspectedAt != null;

  bool get hasSuccessfulInspection => inspectionStatus.isSuccessful;

  bool get hasAttemptedInspection => inspectionStatus.hasAttemptedInspection;

  bool get hasInspectionLimitation => inspectionStatus.hasInspectionLimitation;

  bool get hasInspectionMessage =>
      inspectionMessage != null && inspectionMessage!.trim().isNotEmpty;

  bool get hasRequestedSettings =>
      requestedSettings != null && requestedSettings!.isNotEmpty;

  bool get isMono => numChannels == 1;

  bool get isStereo => numChannels == 2;

  bool get isImported => source.isImported;

  bool get isSynthetic => source.isSynthetic;

  double? get fileSizeMegabytes {
    if (fileSizeBytes == null) {
      return null;
    }

    return fileSizeBytes! / 1000000;
  }

  double? get durationSeconds {
    if (duration == null) {
      return null;
    }

    return duration!.inMicroseconds / Duration.microsecondsPerSecond;
  }

  double? get nyquistFrequency {
    if (sampleRate == null) {
      return null;
    }

    return sampleRate! / 2;
  }

  Map<String, dynamic> toJson() {
    return {
      'source': source.name,
      'originalFileName': originalFileName,
      'detectedFormat': detectedFormat.name,
      'codec': codec,
      'sampleRate': sampleRate,
      'numChannels': numChannels,
      'bitsPerSample': bitsPerSample,
      'bitRate': bitRate,
      'fileSizeBytes': fileSizeBytes,
      'durationMicroseconds': duration?.inMicroseconds,
      'deviceName': deviceName,
      'acquiredAt': acquiredAt?.toUtc().toIso8601String(),
      'importedAt': importedAt?.toUtc().toIso8601String(),
      'inspectedAt': inspectedAt?.toUtc().toIso8601String(),
      'inspectionStatus': inspectionStatus.name,
      'inspectionAttemptedAt': inspectionAttemptedAt?.toUtc().toIso8601String(),
      'inspectionMessage': inspectionMessage,
      if (captureEndReason != AudioCaptureEndReason.unknown)
        'captureEndReason': captureEndReason.name,
      if (captureEndedAt != null)
        'captureEndedAt': captureEndedAt!.toUtc().toIso8601String(),
      if (interruptionDetectedAt != null)
        'interruptionDetectedAt':
            interruptionDetectedAt!.toUtc().toIso8601String(),
      if (wasRecovered != null) 'wasRecovered': wasRecovered,
      if (captureWarning != null) 'captureWarning': captureWarning,
      'sha256Checksum': sha256Checksum?.toLowerCase(),
      'requestedSettings': requestedSettings,
    };
  }

  factory AudioMetadata.fromJson(
    Map<String, dynamic> json,
  ) {
    final formatName = json['detectedFormat'];

    final format = AudioFormat.values.firstWhere(
      (value) => value.name == formatName,
      orElse: () => AudioFormat.unknown,
    );

    final durationMicroseconds = json['durationMicroseconds'] as int?;

    return AudioMetadata(
      source: AudioSourceResolver.fromValue(
        json['source'] as String?,
      ),
      originalFileName: json['originalFileName'] as String?,
      detectedFormat: format,
      codec: json['codec'] as String?,
      sampleRate: json['sampleRate'] as int?,
      numChannels: json['numChannels'] as int?,
      bitsPerSample: json['bitsPerSample'] as int?,
      bitRate: json['bitRate'] as int?,
      fileSizeBytes: json['fileSizeBytes'] as int?,
      duration: durationMicroseconds == null
          ? null
          : Duration(
              microseconds: durationMicroseconds,
            ),
      deviceName: json['deviceName'] as String?,
      acquiredAt: _parseDate(json['acquiredAt']),
      importedAt: _parseDate(json['importedAt']),
      inspectedAt: _parseDate(json['inspectedAt']),
      inspectionStatus: json['inspectionStatus'] == null
          ? null
          : AudioInspectionStatusResolver.fromValue(
              json['inspectionStatus'] as String?,
            ),
      inspectionAttemptedAt: _parseDate(json['inspectionAttemptedAt']),
      inspectionMessage: json['inspectionMessage'] as String?,
      captureEndReason: AudioCaptureEndReasonResolver.fromValue(
        json['captureEndReason'] as String?,
      ),
      captureEndedAt: _parseDate(json['captureEndedAt']),
      interruptionDetectedAt: _parseDate(json['interruptionDetectedAt']),
      wasRecovered: json['wasRecovered'] as bool?,
      captureWarning: json['captureWarning'] as String?,
      sha256Checksum: json['sha256Checksum'] as String?,
      requestedSettings: json['requestedSettings'] == null
          ? null
          : Map<String, Object?>.from(
              json['requestedSettings'] as Map,
            ),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    return DateTime.parse(value as String).toUtc();
  }
}
