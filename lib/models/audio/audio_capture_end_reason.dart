enum AudioCaptureEndReason {
  unknown,
  userStopped,
  recorderPaused,
  recorderStopped,
  stopFailure,
  startupFailure,
}

extension AudioCaptureEndReasonDetails on AudioCaptureEndReason {
  String get label => switch (this) {
        AudioCaptureEndReason.unknown => 'Unknown completion status',
        AudioCaptureEndReason.userStopped => 'Stopped by user',
        AudioCaptureEndReason.recorderPaused => 'Unexpected recorder pause',
        AudioCaptureEndReason.recorderStopped => 'Unexpected recorder stop',
        AudioCaptureEndReason.stopFailure => 'Recording finalization failure',
        AudioCaptureEndReason.startupFailure => 'Recording startup failure',
      };

  bool get wasInterrupted =>
      this == AudioCaptureEndReason.recorderPaused ||
      this == AudioCaptureEndReason.recorderStopped;

  bool get endedNormally => this == AudioCaptureEndReason.userStopped;

  bool get hasKnownOutcome => this != AudioCaptureEndReason.unknown;

  bool get requiresReview =>
      wasInterrupted ||
      this == AudioCaptureEndReason.stopFailure ||
      this == AudioCaptureEndReason.startupFailure;
}

class AudioCaptureEndReasonResolver {
  const AudioCaptureEndReasonResolver._();

  static AudioCaptureEndReason fromValue(String? value) {
    return AudioCaptureEndReason.values.firstWhere(
      (reason) => reason.name == value,
      orElse: () => AudioCaptureEndReason.unknown,
    );
  }
}
