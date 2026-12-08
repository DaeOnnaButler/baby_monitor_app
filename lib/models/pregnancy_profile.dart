import '../core/utils/id_generator.dart';
import 'baby_profile.dart';
import 'pregnancy_status.dart';

class PregnancyProfile {
  final String id;
  final String name;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? endedAt;

  final PregnancyStatus status;

  // Null means the number of expected babies is unknown.
  final int? expectedBabyCount;

  final List<BabyProfile> babies;

  PregnancyProfile({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.name = '',
    this.dueDate,
    this.endedAt,
    this.status = PregnancyStatus.active,
    this.expectedBabyCount,
    List<BabyProfile> babies = const [],
  }) : babies = List.unmodifiable(babies) {
    if (expectedBabyCount != null && expectedBabyCount! < 1) {
      throw ArgumentError('Invalid expected baby count.');
    }

    if (babies.any((baby) => baby.pregnancyId != id)) {
      throw ArgumentError(
        'All babies must belong to this pregnancy.',
      );
    }

    if (babies.map((baby) => baby.id).toSet().length != babies.length) {
      throw ArgumentError('Duplicate baby identifiers.');
    }
  }

  factory PregnancyProfile.create({
    String name = '',
    DateTime? dueDate,
    int? expectedBabyCount,
  }) {
    if (expectedBabyCount != null && expectedBabyCount < 1) {
      throw ArgumentError('Invalid expected baby count.');
    }

    final id = IdGenerator.pregnancyId();
    final now = DateTime.now().toUtc();

    final babies = List<BabyProfile>.generate(
      expectedBabyCount ?? 0,
      (index) => BabyProfile.create(
        pregnancyId: id,
        label: defaultBabyLabel(index),
      ),
    );

    return PregnancyProfile(
      id: id,
      name: name,
      dueDate: dueDate,
      createdAt: now,
      updatedAt: now,
      expectedBabyCount: expectedBabyCount,
      babies: babies,
    );
  }

  static String defaultBabyLabel(int index) {
    if (index < 26) {
      return 'Baby ${String.fromCharCode(65 + index)}';
    }

    return 'Baby ${index + 1}';
  }

  String get displayName {
    if (name.trim().isNotEmpty) {
      return name.trim();
    }

    return 'My Pregnancy Journey';
  }

  bool get hasDueDate => dueDate != null;

  bool get isPluralityKnown => expectedBabyCount != null;

  bool get isMultiplePregnancy =>
      expectedBabyCount != null && expectedBabyCount! > 1;

  bool get isActive => status == PregnancyStatus.active;

  bool get isHistorical => status.isHistorical;

  bool get allowsPregnancyUpdates => status.allowsPregnancyUpdates;

  List<BabyProfile> get activeBabies => List.unmodifiable(
        babies.where((baby) => !baby.isArchived),
      );

  int get activeBabyCount => activeBabies.length;

  String get pluralityLabel {
    switch (expectedBabyCount) {
      case null:
        return 'Not yet confirmed';
      case 1:
        return 'One baby';
      case 2:
        return 'Twins';
      case 3:
        return 'Triplets';
      case 4:
        return 'Quadruplets';
      case 5:
        return 'Quintuplets';
      default:
        return '$expectedBabyCount babies';
    }
  }

  PregnancyProfile copyWith({
    String? name,
    DateTime? dueDate,
    DateTime? endedAt,
    PregnancyStatus? status,
    int? expectedBabyCount,
    List<BabyProfile>? babies,
    bool clearDueDate = false,
    bool clearEndedAt = false,
    bool clearExpectedBabyCount = false,
  }) {
    return PregnancyProfile(
      id: id,
      name: name ?? this.name,
      dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc(),
      endedAt: clearEndedAt ? null : endedAt ?? this.endedAt,
      status: status ?? this.status,
      expectedBabyCount: clearExpectedBabyCount
          ? null
          : expectedBabyCount ?? this.expectedBabyCount,
      babies: babies ?? this.babies,
    );
  }

  static String? _dateOnly(DateTime? date) {
    if (date == null) return null;

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dueDate': _dateOnly(dueDate),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
      'status': status.name,
      'expectedBabyCount': expectedBabyCount,
      'babies': babies.map((baby) => baby.toJson()).toList(),
    };
  }

  factory PregnancyProfile.fromJson(
    Map<String, dynamic> json,
  ) {
    return PregnancyProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] as String,
      ),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      status: PregnancyStatus.values.byName(
        json['status'] as String,
      ),
      expectedBabyCount: json['expectedBabyCount'] as int?,
      babies: (json['babies'] as List<dynamic>? ?? [])
          .map(
            (baby) => BabyProfile.fromJson(
              Map<String, dynamic>.from(baby as Map),
            ),
          )
          .toList(),
    );
  }
}
