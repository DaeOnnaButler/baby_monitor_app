class AudioRecording {
  final String id;
  final String name;
  final String fileName;
  final DateTime createdAt;
  final Duration duration;
  final String notes;
  final bool isFavorite;

  const AudioRecording({
    required this.id,
    required this.name,
    required this.fileName,
    required this.createdAt,
    required this.duration,
    this.notes = '',
    this.isFavorite = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'fileName': fileName,
      'createdAt': createdAt.toIso8601String(),
      'durationMilliseconds': duration.inMilliseconds,
      'notes': notes,
      'isFavorite': isFavorite,
    };
  }

  factory AudioRecording.fromJson(Map<String, dynamic> json) {
    return AudioRecording(
      id: json['id'] as String,
      name: json['name'] as String,
      fileName: json['fileName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      duration: Duration(
        milliseconds: json['durationMilliseconds'] as int,
      ),
      notes: json['notes'] as String? ?? '',
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }

  AudioRecording copyWith({
    String? name,
    String? notes,
    bool? isFavorite,
  }) {
    return AudioRecording(
      id: id,
      name: name ?? this.name,
      fileName: fileName,
      createdAt: createdAt,
      duration: duration,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
