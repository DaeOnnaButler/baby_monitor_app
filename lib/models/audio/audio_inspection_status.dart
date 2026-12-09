/// Describes the outcome of technical audio inspection.
///
/// Inspection status is independent of file integrity
/// and does not indicate clinical or acoustic quality.
enum AudioInspectionStatus {
  notInspected,
  inspected,
  unsupportedFormat,
  invalidAudio,
}

extension AudioInspectionStatusExtension on AudioInspectionStatus {
  String get label {
    switch (this) {
      case AudioInspectionStatus.notInspected:
        return 'Not inspected';

      case AudioInspectionStatus.inspected:
        return 'Successfully inspected';

      case AudioInspectionStatus.unsupportedFormat:
        return 'Unsupported audio format';

      case AudioInspectionStatus.invalidAudio:
        return 'Invalid audio structure';
    }
  }

  String get description {
    switch (this) {
      case AudioInspectionStatus.notInspected:
        return 'Technical audio inspection has not been performed.';

      case AudioInspectionStatus.inspected:
        return 'Supported technical properties were extracted from the audio file.';

      case AudioInspectionStatus.unsupportedFormat:
        return 'The original file is preserved, but its format or encoding is not currently supported.';

      case AudioInspectionStatus.invalidAudio:
        return 'The original file is preserved, but its audio structure failed validation.';
    }
  }

  bool get isSuccessful => this == AudioInspectionStatus.inspected;

  bool get hasAttemptedInspection => this != AudioInspectionStatus.notInspected;

  bool get hasInspectionLimitation =>
      this == AudioInspectionStatus.unsupportedFormat ||
      this == AudioInspectionStatus.invalidAudio;

  bool get isUnsupported => this == AudioInspectionStatus.unsupportedFormat;

  bool get isInvalid => this == AudioInspectionStatus.invalidAudio;
}

class AudioInspectionStatusResolver {
  AudioInspectionStatusResolver._();

  static AudioInspectionStatus fromValue(
    String? value,
  ) {
    return AudioInspectionStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => AudioInspectionStatus.notInspected,
    );
  }
}
