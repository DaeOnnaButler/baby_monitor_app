import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';

void main() {
  group('WellnessEntry', () {
    test('Creates a general wellness entry', () {
      final entry = WellnessEntry.create();

      expect(entry.id, isNotEmpty);
      expect(entry.pregnancyId, isNull);
      expect(entry.isGeneralWellnessEntry, isTrue);
      expect(entry.hasPregnancyAssociation, isFalse);
    });

    test('Creates a pregnancy-specific wellness entry', () {
      final entry = WellnessEntry.create(
        pregnancyId: 'pregnancy-001',
      );

      expect(entry.pregnancyId, 'pregnancy-001');
      expect(entry.hasPregnancyAssociation, isTrue);
      expect(entry.belongsToPregnancy('pregnancy-001'), isTrue);
      expect(entry.belongsToPregnancy('pregnancy-002'), isFalse);
    });

    test('Multiple entries receive unique identifiers', () {
      final first = WellnessEntry.create();
      final second = WellnessEntry.create();

      expect(first.id, isNot(second.id));
    });

    test('Supports multiple entries on the same day', () {
      final date = DateTime(2026, 12, 8);

      final first = WellnessEntry.create(entryDate: date);
      final second = WellnessEntry.create(entryDate: date);

      expect(first.entryDate, second.entryDate);
      expect(first.id, isNot(second.id));
    });

    test('Supports backdated wellness entries', () {
      final date = DateTime(2026, 11, 20, 14, 30);

      final entry = WellnessEntry.create(
        entryDate: date,
      );

      expect(entry.entryDate, date);
    });

    test('All wellness fields are initially optional', () {
      final entry = WellnessEntry.create();

      expect(entry.mood, isNull);
      expect(entry.stress, isNull);
      expect(entry.anxiety, isNull);
      expect(entry.sleepHours, isNull);
      expect(entry.sleepQuality, isNull);
      expect(entry.energy, isNull);
      expect(entry.discomfort, isNull);
      expect(entry.activityMinutes, isNull);
      expect(entry.waterIntakeMl, isNull);
      expect(entry.appetite, isNull);
      expect(entry.symptoms, isEmpty);
      expect(entry.journalEntry, isEmpty);
      expect(entry.hasContent, isFalse);
    });

    test('Recognizes emotional wellness information', () {
      final entry = WellnessEntry.create().copyWith(
        mood: 4,
        stress: 2,
        anxiety: 1,
      );

      expect(entry.mood, 4);
      expect(entry.stress, 2);
      expect(entry.anxiety, 1);
      expect(entry.hasEmotionalWellness, isTrue);
      expect(entry.hasContent, isTrue);
    });

    test('Recognizes sleep and energy information', () {
      final entry = WellnessEntry.create().copyWith(
        sleepHours: 7.5,
        sleepQuality: 4,
        energy: 3,
      );

      expect(entry.sleepHours, 7.5);
      expect(entry.sleepQuality, 4);
      expect(entry.energy, 3);
      expect(entry.hasSleepInformation, isTrue);
    });

    test('Recognizes physical wellness information', () {
      final entry = WellnessEntry.create().copyWith(
        symptoms: ['Fatigue', 'Headache'],
        discomfort: 2,
        activityMinutes: 30,
        physicalNotes: 'Went for a walk.',
      );

      expect(entry.symptoms.length, 2);
      expect(entry.discomfort, 2);
      expect(entry.activityMinutes, 30);
      expect(entry.hasPhysicalWellness, isTrue);
    });

    test('Recognizes hydration and nutrition information', () {
      final entry = WellnessEntry.create().copyWith(
        waterIntakeMl: 1500,
        appetite: 4,
        nutritionNotes: 'Fictional nutrition entry.',
      );

      expect(entry.waterIntakeMl, 1500);
      expect(entry.appetite, 4);
      expect(entry.hasNutritionInformation, isTrue);
    });

    test('Recognizes pregnancy observations', () {
      final entry = WellnessEntry.create(
        pregnancyId: 'pregnancy-001',
      ).copyWith(
        pregnancyObservations: 'Personal observation.',
        movementNotes: 'Fictional movement notes.',
      );

      expect(entry.hasPregnancyObservations, isTrue);
      expect(entry.hasContent, isTrue);
    });

    test('Supports standalone journal entries', () {
      final entry = WellnessEntry.create().copyWith(
        journalEntry: 'A fictional journal entry.',
      );

      expect(entry.hasJournalEntry, isTrue);
      expect(entry.hasContent, isTrue);
      expect(entry.isGeneralWellnessEntry, isTrue);
    });

    test('Recognizes appointment information', () {
      final entry = WellnessEntry.create().copyWith(
        appointmentNotes: 'Fictional appointment notes.',
        providerQuestions: 'Questions for my provider.',
      );

      expect(entry.hasAppointmentInformation, isTrue);
      expect(entry.hasContent, isTrue);
    });

    test('Rejects ratings below the supported range', () {
      expect(
        () => WellnessEntry.create().copyWith(mood: 0),
        throwsArgumentError,
      );
    });

    test('Rejects ratings above the supported range', () {
      expect(
        () => WellnessEntry.create().copyWith(stress: 6),
        throwsArgumentError,
      );
    });

    test('Validates all wellness rating fields', () {
      final entry = WellnessEntry.create();

      final invalidUpdates = <WellnessEntry Function()>[
        () => entry.copyWith(mood: 6),
        () => entry.copyWith(stress: 0),
        () => entry.copyWith(anxiety: -1),
        () => entry.copyWith(sleepQuality: 6),
        () => entry.copyWith(energy: 0),
        () => entry.copyWith(discomfort: 6),
        () => entry.copyWith(appetite: 0),
      ];

      for (final update in invalidUpdates) {
        expect(update, throwsArgumentError);
      }
    });

    test('Rejects invalid sleep duration', () {
      final entry = WellnessEntry.create();

      expect(
        () => entry.copyWith(sleepHours: -1),
        throwsArgumentError,
      );

      expect(
        () => entry.copyWith(sleepHours: 25),
        throwsArgumentError,
      );

      expect(
        () => entry.copyWith(sleepHours: double.nan),
        throwsArgumentError,
      );
    });

    test('Rejects invalid activity duration', () {
      final entry = WellnessEntry.create();

      expect(
        () => entry.copyWith(activityMinutes: -1),
        throwsArgumentError,
      );

      expect(
        () => entry.copyWith(activityMinutes: 1441),
        throwsArgumentError,
      );
    });

    test('Rejects invalid hydration values', () {
      final entry = WellnessEntry.create();

      expect(
        () => entry.copyWith(waterIntakeMl: -100),
        throwsArgumentError,
      );

      expect(
        () => entry.copyWith(
          waterIntakeMl: double.infinity,
        ),
        throwsArgumentError,
      );

      expect(
        () => entry.copyWith(waterIntakeMl: double.nan),
        throwsArgumentError,
      );
    });

    test('Distinguishes explicit zero values from missing data', () {
      final empty = WellnessEntry.create();

      final updated = empty.copyWith(
        sleepHours: 0,
        activityMinutes: 0,
        waterIntakeMl: 0,
      );

      expect(empty.sleepHours, isNull);
      expect(empty.activityMinutes, isNull);
      expect(empty.waterIntakeMl, isNull);

      expect(updated.sleepHours, 0);
      expect(updated.activityMinutes, 0);
      expect(updated.waterIntakeMl, 0);

      expect(updated.hasContent, isTrue);
    });

    test('Removes duplicate and empty symptoms', () {
      final entry = WellnessEntry.create().copyWith(
        symptoms: [
          'Fatigue',
          'Fatigue',
          '',
          '  Headache  ',
          ' ',
        ],
      );

      expect(
        entry.symptoms,
        ['Fatigue', 'Headache'],
      );
    });

    test('Symptoms cannot be modified externally', () {
      final symptoms = ['Fatigue'];

      final entry = WellnessEntry.create().copyWith(
        symptoms: symptoms,
      );

      symptoms.add('Headache');

      expect(entry.symptoms, ['Fatigue']);

      expect(
        () => entry.symptoms.add('Nausea'),
        throwsUnsupportedError,
      );
    });

    test('Rejects an empty pregnancy identifier', () {
      expect(
        () => WellnessEntry.create(pregnancyId: ''),
        throwsArgumentError,
      );

      expect(
        () => WellnessEntry.create(pregnancyId: ' '),
        throwsArgumentError,
      );
    });

    test('Editing preserves entry identity and creation time', () {
      final original = WellnessEntry.create().copyWith(
        mood: 3,
        journalEntry: 'Original entry.',
      );

      final updated = original.copyWith(
        mood: 5,
        journalEntry: 'Updated entry.',
      );

      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
      expect(updated.entryDate, original.entryDate);
      expect(
        updated.updatedAt.isBefore(original.updatedAt),
        isFalse,
      );

      expect(original.mood, 3);
      expect(updated.mood, 5);
      expect(updated.journalEntry, 'Updated entry.');
    });

    test('Editing one field preserves other wellness information', () {
      final original = WellnessEntry.create(
        pregnancyId: 'pregnancy-001',
      ).copyWith(
        mood: 4,
        energy: 3,
        sleepHours: 8,
        symptoms: ['Fatigue'],
        journalEntry: 'Original journal.',
      );

      final updated = original.copyWith(
        energy: 5,
      );

      expect(updated.mood, 4);
      expect(updated.energy, 5);
      expect(updated.sleepHours, 8);
      expect(updated.symptoms, ['Fatigue']);
      expect(updated.journalEntry, 'Original journal.');
      expect(updated.pregnancyId, 'pregnancy-001');
    });

    test('Previously entered optional values can be cleared', () {
      final original = WellnessEntry.create().copyWith(
        mood: 4,
        stress: 2,
        anxiety: 1,
        sleepHours: 8,
        sleepQuality: 4,
        energy: 3,
        discomfort: 2,
        activityMinutes: 30,
        waterIntakeMl: 1500,
        appetite: 4,
      );

      final updated = original.copyWith(
        clearMood: true,
        clearStress: true,
        clearAnxiety: true,
        clearSleepHours: true,
        clearSleepQuality: true,
        clearEnergy: true,
        clearDiscomfort: true,
        clearActivityMinutes: true,
        clearWaterIntake: true,
        clearAppetite: true,
      );

      expect(updated.mood, isNull);
      expect(updated.stress, isNull);
      expect(updated.anxiety, isNull);
      expect(updated.sleepHours, isNull);
      expect(updated.sleepQuality, isNull);
      expect(updated.energy, isNull);
      expect(updated.discomfort, isNull);
      expect(updated.activityMinutes, isNull);
      expect(updated.waterIntakeMl, isNull);
      expect(updated.appetite, isNull);
      expect(updated.hasContent, isFalse);
    });

    test('Pregnancy association can be changed or removed', () {
      final original = WellnessEntry.create(
        pregnancyId: 'pregnancy-001',
      ).copyWith(
        journalEntry: 'Preserved journal.',
      );

      final reassigned = original.copyWith(
        pregnancyId: 'pregnancy-002',
      );

      final unassigned = reassigned.copyWith(
        clearPregnancy: true,
      );

      expect(reassigned.pregnancyId, 'pregnancy-002');
      expect(unassigned.pregnancyId, isNull);
      expect(unassigned.id, original.id);
      expect(unassigned.journalEntry, original.journalEntry);
    });

    test('Complete entry survives JSON serialization', () {
      final original = WellnessEntry.create(
        pregnancyId: 'pregnancy-001',
        entryDate: DateTime(2026, 12, 8, 10, 30),
      ).copyWith(
        mood: 4,
        stress: 2,
        anxiety: 1,
        sleepHours: 7.5,
        sleepQuality: 4,
        energy: 3,
        symptoms: ['Fatigue', 'Headache'],
        discomfort: 2,
        activityMinutes: 30,
        physicalNotes: 'Physical notes.',
        waterIntakeMl: 1500,
        appetite: 4,
        nutritionNotes: 'Nutrition notes.',
        pregnancyObservations: 'Personal observations.',
        movementNotes: 'Movement notes.',
        journalEntry: 'Journal entry.',
        appointmentNotes: 'Appointment notes.',
        providerQuestions: 'Provider questions.',
      );

      final restored = WellnessEntry.fromJson(
        original.toJson(),
      );

      expect(restored.toJson(), original.toJson());
    });

    test('Missing optional fields survive JSON serialization', () {
      final original = WellnessEntry.create();

      final restored = WellnessEntry.fromJson(
        original.toJson(),
      );

      expect(restored.toJson(), original.toJson());
      expect(restored.hasContent, isFalse);
      expect(restored.pregnancyId, isNull);
      expect(restored.mood, isNull);
    });

    test('Supports minimal JSON metadata', () {
      final original = WellnessEntry.create();

      final restored = WellnessEntry.fromJson({
        'id': original.id,
        'entryDate': original.entryDate.toIso8601String(),
        'createdAt': original.createdAt.toIso8601String(),
        'updatedAt': original.updatedAt.toIso8601String(),
      });

      expect(restored.id, original.id);
      expect(restored.hasContent, isFalse);
      expect(restored.isGeneralWellnessEntry, isTrue);
    });

    test('Whitespace-only notes do not count as content', () {
      final entry = WellnessEntry.create().copyWith(
        journalEntry: '   ',
        physicalNotes: ' ',
        nutritionNotes: ' ',
        appointmentNotes: ' ',
        providerQuestions: ' ',
        pregnancyObservations: ' ',
        movementNotes: ' ',
      );

      expect(entry.hasContent, isFalse);
    });

    test('Rejects an update timestamp before creation', () {
      expect(
        () => WellnessEntry(
          id: 'wellness-001',
          entryDate: DateTime(2026, 12, 8),
          createdAt: DateTime.utc(2026, 12, 8),
          updatedAt: DateTime.utc(2026, 12, 7),
        ),
        throwsArgumentError,
      );
    });

    test('Rejects an empty wellness entry identifier', () {
      final now = DateTime.now().toUtc();

      expect(
        () => WellnessEntry(
          id: '',
          entryDate: now,
          createdAt: now,
          updatedAt: now,
        ),
        throwsArgumentError,
      );
    });
  });
}
