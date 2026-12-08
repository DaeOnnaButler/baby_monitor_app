import '../core/utils/id_generator.dart';

class WellnessEntry {
  final String id;
  final String? pregnancyId;

  final DateTime entryDate;
  final String calendarDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Emotional wellness
  final int? mood;
  final int? stress;
  final int? anxiety;

  // Sleep and rest
  final double? sleepHours;
  final int? sleepQuality;
  final int? energy;

  // Physical wellness
  final List<String> symptoms;
  final bool symptomsReported;
  final int? discomfort;
  final int? activityMinutes;
  final String physicalNotes;

  // Hydration and nutrition
  final double? waterIntakeMl;
  final int? appetite;
  final String nutritionNotes;

  // Pregnancy observations
  final String pregnancyObservations;
  final String movementNotes;

  // Personal journal
  final String journalEntry;

  // Appointments
  final String appointmentNotes;
  final String providerQuestions;

  WellnessEntry({
    required this.id,
    this.pregnancyId,
    required this.entryDate,
    String? calendarDate,
    required this.createdAt,
    required this.updatedAt,
    this.mood,
    this.stress,
    this.anxiety,
    this.sleepHours,
    this.sleepQuality,
    this.energy,
    List<String> symptoms = const [],
    bool? symptomsReported,
    this.discomfort,
    this.activityMinutes,
    this.physicalNotes = '',
    this.waterIntakeMl,
    this.appetite,
    this.nutritionNotes = '',
    this.pregnancyObservations = '',
    this.movementNotes = '',
    this.journalEntry = '',
    this.appointmentNotes = '',
    this.providerQuestions = '',
  })  : calendarDate = calendarDate ?? calendarDateFor(entryDate),
        symptomsReported =
            symptomsReported ?? symptoms.any((item) => item.trim().isNotEmpty),
        symptoms = List<String>.unmodifiable(
          symptoms
              .map((symptom) => symptom.trim())
              .where((symptom) => symptom.isNotEmpty)
              .toSet(),
        ) {
    if (id.trim().isEmpty) {
      throw ArgumentError('Entry ID cannot be empty.');
    }

    if (pregnancyId != null && pregnancyId!.trim().isEmpty) {
      throw ArgumentError(
        'Pregnancy ID cannot be empty.',
      );
    }

    final parsedDate = DateTime.tryParse(this.calendarDate);

    if (parsedDate == null ||
        calendarDateFor(parsedDate) != this.calendarDate) {
      throw ArgumentError('Invalid calendar date.');
    }

    if (!this.symptomsReported && this.symptoms.isNotEmpty) {
      throw ArgumentError(
        'Unreported symptoms cannot contain selected symptoms.',
      );
    }

    _validateRating(mood, 'Mood');
    _validateRating(stress, 'Stress');
    _validateRating(anxiety, 'Anxiety');
    _validateRating(sleepQuality, 'Sleep quality');
    _validateRating(energy, 'Energy');
    _validateRating(discomfort, 'Discomfort');
    _validateRating(appetite, 'Appetite');

    if (sleepHours != null &&
        (!sleepHours!.isFinite || sleepHours! < 0 || sleepHours! > 24)) {
      throw ArgumentError(
        'Sleep hours must be between 0 and 24.',
      );
    }

    if (activityMinutes != null &&
        (activityMinutes! < 0 || activityMinutes! > 1440)) {
      throw ArgumentError(
        'Activity minutes must be between 0 and 1440.',
      );
    }

    if (waterIntakeMl != null &&
        (!waterIntakeMl!.isFinite || waterIntakeMl! < 0)) {
      throw ArgumentError(
        'Water intake must be a finite, non-negative value.',
      );
    }

    if (updatedAt.isBefore(createdAt)) {
      throw ArgumentError(
        'Updated time cannot precede creation time.',
      );
    }
  }

  static String calendarDateFor(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  bool get explicitlyReportedNoSymptoms => symptomsReported && symptoms.isEmpty;

  static void _validateRating(
    int? value,
    String field,
  ) {
    if (value != null && (value < 1 || value > 5)) {
      throw ArgumentError(
        '$field must be between 1 and 5.',
      );
    }
  }

  factory WellnessEntry.create({
    String? pregnancyId,
    DateTime? entryDate,
  }) {
    final now = DateTime.now().toUtc();

    return WellnessEntry(
      id: IdGenerator.wellnessEntryId(),
      pregnancyId: pregnancyId,
      entryDate: entryDate ?? DateTime.now(),
      createdAt: now,
      updatedAt: now,
    );
  }

  bool get hasPregnancyAssociation => pregnancyId != null;

  bool get isGeneralWellnessEntry => pregnancyId == null;

  bool get hasEmotionalWellness =>
      mood != null || stress != null || anxiety != null;

  bool get hasSleepInformation =>
      sleepHours != null || sleepQuality != null || energy != null;

  bool get hasPhysicalWellness =>
      symptomsReported ||
      discomfort != null ||
      activityMinutes != null ||
      physicalNotes.trim().isNotEmpty;

  bool get hasNutritionInformation =>
      waterIntakeMl != null ||
      appetite != null ||
      nutritionNotes.trim().isNotEmpty;

  bool get hasPregnancyObservations =>
      pregnancyObservations.trim().isNotEmpty ||
      movementNotes.trim().isNotEmpty;

  bool get hasJournalEntry => journalEntry.trim().isNotEmpty;

  bool get hasAppointmentInformation =>
      appointmentNotes.trim().isNotEmpty || providerQuestions.trim().isNotEmpty;

  bool get hasContent =>
      hasEmotionalWellness ||
      hasSleepInformation ||
      hasPhysicalWellness ||
      hasNutritionInformation ||
      hasPregnancyObservations ||
      hasJournalEntry ||
      hasAppointmentInformation;

  bool belongsToPregnancy(String id) {
    return pregnancyId == id;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pregnancyId': pregnancyId,
      'entryDate': entryDate.toIso8601String(),
      'calendarDate': calendarDate,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'mood': mood,
      'stress': stress,
      'anxiety': anxiety,
      'sleepHours': sleepHours,
      'sleepQuality': sleepQuality,
      'energy': energy,
      'symptoms': symptoms,
      'symptomsReported': symptomsReported,
      'discomfort': discomfort,
      'activityMinutes': activityMinutes,
      'physicalNotes': physicalNotes,
      'waterIntakeMl': waterIntakeMl,
      'appetite': appetite,
      'nutritionNotes': nutritionNotes,
      'pregnancyObservations': pregnancyObservations,
      'movementNotes': movementNotes,
      'journalEntry': journalEntry,
      'appointmentNotes': appointmentNotes,
      'providerQuestions': providerQuestions,
    };
  }

  factory WellnessEntry.fromJson(
    Map<String, dynamic> json,
  ) {
    return WellnessEntry(
      id: json['id'] as String,
      pregnancyId: json['pregnancyId'] as String?,
      calendarDate: json['calendarDate'] as String?,
      symptomsReported: json['symptomsReported'] as bool?,
      entryDate: DateTime.parse(
        json['entryDate'] as String,
      ),
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ),
      updatedAt: DateTime.parse(
        json['updatedAt'] as String,
      ),
      mood: json['mood'] as int?,
      stress: json['stress'] as int?,
      anxiety: json['anxiety'] as int?,
      sleepHours: (json['sleepHours'] as num?)?.toDouble(),
      sleepQuality: json['sleepQuality'] as int?,
      energy: json['energy'] as int?,
      symptoms: List<String>.from(
        json['symptoms'] as List? ?? [],
      ),
      discomfort: json['discomfort'] as int?,
      activityMinutes: json['activityMinutes'] as int?,
      physicalNotes: json['physicalNotes'] as String? ?? '',
      waterIntakeMl: (json['waterIntakeMl'] as num?)?.toDouble(),
      appetite: json['appetite'] as int?,
      nutritionNotes: json['nutritionNotes'] as String? ?? '',
      pregnancyObservations: json['pregnancyObservations'] as String? ?? '',
      movementNotes: json['movementNotes'] as String? ?? '',
      journalEntry: json['journalEntry'] as String? ?? '',
      appointmentNotes: json['appointmentNotes'] as String? ?? '',
      providerQuestions: json['providerQuestions'] as String? ?? '',
    );
  }

  WellnessEntry copyWith({
    String? pregnancyId,
    bool clearPregnancy = false,
    DateTime? entryDate,
    int? mood,
    int? stress,
    int? anxiety,
    double? sleepHours,
    int? sleepQuality,
    int? energy,
    List<String>? symptoms,
    bool? symptomsReported,
    bool clearSymptoms = false,
    int? discomfort,
    int? activityMinutes,
    String? physicalNotes,
    double? waterIntakeMl,
    int? appetite,
    String? nutritionNotes,
    String? pregnancyObservations,
    String? movementNotes,
    String? journalEntry,
    String? appointmentNotes,
    String? providerQuestions,
    bool clearMood = false,
    bool clearStress = false,
    bool clearAnxiety = false,
    bool clearSleepHours = false,
    bool clearSleepQuality = false,
    bool clearEnergy = false,
    bool clearDiscomfort = false,
    bool clearActivityMinutes = false,
    bool clearWaterIntake = false,
    bool clearAppetite = false,
  }) {
    return WellnessEntry(
      id: id,
      pregnancyId: clearPregnancy ? null : pregnancyId ?? this.pregnancyId,
      entryDate: entryDate ?? this.entryDate,
      calendarDate:
          entryDate == null ? calendarDate : calendarDateFor(entryDate),
      createdAt: createdAt,
      updatedAt: DateTime.now().toUtc().isBefore(updatedAt)
          ? updatedAt
          : DateTime.now().toUtc(),
      mood: clearMood ? null : mood ?? this.mood,
      stress: clearStress ? null : stress ?? this.stress,
      anxiety: clearAnxiety ? null : anxiety ?? this.anxiety,
      sleepHours: clearSleepHours ? null : sleepHours ?? this.sleepHours,
      sleepQuality:
          clearSleepQuality ? null : sleepQuality ?? this.sleepQuality,
      energy: clearEnergy ? null : energy ?? this.energy,
      symptoms: clearSymptoms ? const [] : symptoms ?? this.symptoms,
      symptomsReported: clearSymptoms
          ? false
          : symptomsReported ??
              (symptoms != null ? true : this.symptomsReported),
      discomfort: clearDiscomfort ? null : discomfort ?? this.discomfort,
      activityMinutes:
          clearActivityMinutes ? null : activityMinutes ?? this.activityMinutes,
      physicalNotes: physicalNotes ?? this.physicalNotes,
      waterIntakeMl:
          clearWaterIntake ? null : waterIntakeMl ?? this.waterIntakeMl,
      appetite: clearAppetite ? null : appetite ?? this.appetite,
      nutritionNotes: nutritionNotes ?? this.nutritionNotes,
      pregnancyObservations:
          pregnancyObservations ?? this.pregnancyObservations,
      movementNotes: movementNotes ?? this.movementNotes,
      journalEntry: journalEntry ?? this.journalEntry,
      appointmentNotes: appointmentNotes ?? this.appointmentNotes,
      providerQuestions: providerQuestions ?? this.providerQuestions,
    );
  }
}
