import 'audio/audio_metadata.dart';

class AudioRecording {
  final String id;
  final String name;
  final String fileName;
  final DateTime createdAt;
  final Duration duration;
  final String notes;
  final bool isFavorite;
  final AudioMetadata? audioMetadata;

  // Optional pregnancy and baby associations.
  final String? pregnancyId;
  final List<String> babyIds;

  AudioRecording({
    required this.id,
    required this.name,
    required this.fileName,
    required this.createdAt,
    required this.duration,
    this.notes = '',
    this.isFavorite = false,
    this.audioMetadata,
    this.pregnancyId,
    List<String> babyIds = const [],
  }) : babyIds = List<String>.unmodifiable(
          babyIds.toSet(),
        ) {
    if (pregnancyId != null && pregnancyId!.trim().isEmpty) {
      throw ArgumentError(
        'Pregnancy ID cannot be empty.',
      );
    }

    if (pregnancyId == null && this.babyIds.isNotEmpty) {
      throw ArgumentError(
        'Baby associations require a pregnancy.',
      );
    }

    if (this.babyIds.any(
          (babyId) => babyId.trim().isEmpty,
        )) {
      throw ArgumentError(
        'Baby IDs cannot be empty.',
      );
    }
  }

  // Association helpers.

  bool get hasAudioMetadata => audioMetadata != null;

  /// Whether the recording has a successfully measured duration.
  bool get hasMeasuredDuration =>
      audioMetadata?.hasSuccessfulInspection == true &&
      audioMetadata?.duration != null;

  /// Prefer measured audio duration while preserving the
  /// original supplied duration for backward compatibility.
  Duration get effectiveDuration =>
      hasMeasuredDuration ? audioMetadata!.duration! : duration;

  /// Describes the provenance of the displayed duration.
  String get durationSourceLabel =>
      hasMeasuredDuration ? 'Measured duration' : 'Estimated duration';

  bool get hasPregnancy => pregnancyId != null;

  bool get hasBabyAssociations => babyIds.isNotEmpty;

  bool get isUnassigned => pregnancyId == null;

  bool belongsToPregnancy(String id) {
    return pregnancyId == id;
  }

  bool belongsToBaby(String id) {
    return babyIds.contains(id);
  }

  // Convert recording metadata to JSON.

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'fileName': fileName,
      'createdAt': createdAt.toIso8601String(),
      'durationMilliseconds': duration.inMilliseconds,
      'notes': notes,
      'isFavorite': isFavorite,
      'pregnancyId': pregnancyId,
      'babyIds': babyIds,
      if (audioMetadata != null) 'audioMetadata': audioMetadata!.toJson(),
    };
  }

  // Supports both existing and new recording metadata.

  factory AudioRecording.fromJson(
    Map<String, dynamic> json,
  ) {
    return AudioRecording(
      id: json['id'] as String,
      name: json['name'] as String,
      fileName: json['fileName'] as String,
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ),
      duration: Duration(
        milliseconds: json['durationMilliseconds'] as int,
      ),
      notes: json['notes'] as String? ?? '',
      isFavorite: json['isFavorite'] as bool? ?? false,
      audioMetadata: json['audioMetadata'] == null
          ? null
          : AudioMetadata.fromJson(
              Map<String, dynamic>.from(
                json['audioMetadata'] as Map,
              ),
            ),
      pregnancyId: json['pregnancyId'] as String?,
      babyIds: (json['babyIds'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }

  // Update metadata while preserving the original
  // recording identity and audio file.

  AudioRecording copyWith({
    String? name,
    String? notes,
    bool? isFavorite,
    String? pregnancyId,
    List<String>? babyIds,
    bool clearPregnancy = false,
  }) {
    final updatedPregnancyId =
        clearPregnancy ? null : pregnancyId ?? this.pregnancyId;

    final pregnancyChanged = updatedPregnancyId != this.pregnancyId;

    final updatedBabyIds = clearPregnancy
        ? <String>[]
        : babyIds ?? (pregnancyChanged ? <String>[] : this.babyIds);

    return AudioRecording(
      id: id,
      name: name ?? this.name,
      fileName: fileName,
      createdAt: createdAt,
      duration: duration,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      pregnancyId: updatedPregnancyId,
      babyIds: updatedBabyIds,
      audioMetadata: audioMetadata,
    );
  }
}
