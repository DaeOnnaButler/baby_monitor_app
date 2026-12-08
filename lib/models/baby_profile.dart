import '../core/utils/id_generator.dart';

class BabyProfile {
  final String id;
  final String pregnancyId;
  final String label;
  final String nickname;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isArchived;

  const BabyProfile({
    required this.id,
    required this.pregnancyId,
    required this.label,
    required this.createdAt,
    required this.updatedAt,
    this.nickname = '',
    this.isArchived = false,
  });

  factory BabyProfile.create({
    required String pregnancyId,
    required String label,
    String nickname = '',
  }) {
    final now = DateTime.now().toUtc();

    return BabyProfile(
      id: IdGenerator.babyId(),
      pregnancyId: pregnancyId,
      label: label,
      nickname: nickname,
      createdAt: now,
      updatedAt: now,
    );
  }

  String get displayName {
    if (nickname.trim().isNotEmpty) {
      return nickname.trim();
    }

    return label;
  }

  bool get hasNickname => nickname.trim().isNotEmpty;

  BabyProfile copyWith({
    String? label,
    String? nickname,
    bool? isArchived,
  }) {
    return BabyProfile(
      id: id,
      pregnancyId: pregnancyId,
      label: label ?? this.label,
      nickname: nickname ?? this.nickname,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pregnancyId': pregnancyId,
      'label': label,
      'nickname': nickname,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isArchived': isArchived,
    };
  }

  factory BabyProfile.fromJson(Map<String, dynamic> json) {
    return BabyProfile(
      id: json['id'] as String,
      pregnancyId: json['pregnancyId'] as String,
      label: json['label'] as String,
      nickname: json['nickname'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isArchived: json['isArchived'] as bool? ?? false,
    );
  }
}
