import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';

void main() {
  group('Wellness symptom reporting', () {
    test('Symptoms are unanswered by default', () {
      final entry = WellnessEntry.create();

      expect(entry.symptomsReported, isFalse);
      expect(entry.symptoms, isEmpty);
      expect(entry.explicitlyReportedNoSymptoms, isFalse);
      expect(entry.hasContent, isFalse);
    });

    test('Explicitly reporting no symptoms counts as content', () {
      final entry = WellnessEntry.create().copyWith(
        symptomsReported: true,
      );

      expect(entry.symptomsReported, isTrue);
      expect(entry.symptoms, isEmpty);
      expect(entry.explicitlyReportedNoSymptoms, isTrue);
      expect(entry.hasPhysicalWellness, isTrue);
      expect(entry.hasContent, isTrue);
    });

    test('Selecting symptoms marks the question answered', () {
      final entry = WellnessEntry.create().copyWith(
        symptoms: ['Fatigue', 'Headache'],
      );

      expect(entry.symptomsReported, isTrue);
      expect(entry.explicitlyReportedNoSymptoms, isFalse);
      expect(entry.symptoms.length, 2);
    });

    test('Removing selected symptoms can indicate no symptoms', () {
      final original = WellnessEntry.create().copyWith(
        symptoms: ['Fatigue'],
      );

      final updated = original.copyWith(
        symptoms: [],
      );

      expect(updated.symptomsReported, isTrue);
      expect(updated.explicitlyReportedNoSymptoms, isTrue);
    });

    test('Clearing symptoms restores unanswered status', () {
      final original = WellnessEntry.create().copyWith(
        symptoms: ['Fatigue'],
      );

      final updated = original.copyWith(
        clearSymptoms: true,
      );

      expect(updated.symptomsReported, isFalse);
      expect(updated.symptoms, isEmpty);
      expect(updated.hasContent, isFalse);
    });

    test('Unrelated edits preserve symptom reporting status', () {
      final original = WellnessEntry.create().copyWith(
        symptomsReported: true,
      );

      final updated = original.copyWith(
        mood: 4,
      );

      expect(updated.explicitlyReportedNoSymptoms, isTrue);
    });

    test('Rejects contradictory symptom information', () {
      expect(
        () => WellnessEntry.create().copyWith(
          symptoms: ['Fatigue'],
          symptomsReported: false,
        ),
        throwsArgumentError,
      );
    });

    test('Explicit no symptoms survives JSON serialization', () {
      final original = WellnessEntry.create().copyWith(
        symptomsReported: true,
      );

      final restored = WellnessEntry.fromJson(
        original.toJson(),
      );

      expect(restored.explicitlyReportedNoSymptoms, isTrue);
      expect(restored.toJson(), original.toJson());
    });

    test('Legacy empty symptom lists remain unanswered', () {
      final json = WellnessEntry.create().toJson()..remove('symptomsReported');

      final restored = WellnessEntry.fromJson(json);

      expect(restored.symptomsReported, isFalse);
    });

    test('Legacy selected symptoms remain reported', () {
      final json = WellnessEntry.create()
          .copyWith(symptoms: ['Fatigue']).toJson()
        ..remove('symptomsReported');

      final restored = WellnessEntry.fromJson(json);

      expect(restored.symptomsReported, isTrue);
      expect(restored.symptoms, ['Fatigue']);
    });
  });

  group('Wellness calendar dates', () {
    test('Creates a stable calendar date', () {
      final entry = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8, 23, 30),
      );

      expect(entry.calendarDate, '2026-12-08');
    });

    test('Calendar date includes leading zeros', () {
      final entry = WellnessEntry.create(
        entryDate: DateTime(2026, 1, 5),
      );

      expect(entry.calendarDate, '2026-01-05');
    });

    test('Editing wellness information preserves calendar date', () {
      final original = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8),
      );

      final updated = original.copyWith(
        mood: 4,
      );

      expect(updated.calendarDate, original.calendarDate);
    });

    test('Changing entry date updates calendar date', () {
      final original = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8),
      );

      final updated = original.copyWith(
        entryDate: DateTime(2026, 11, 20),
      );

      expect(updated.calendarDate, '2026-11-20');
      expect(updated.id, original.id);
    });

    test('Calendar date survives JSON serialization', () {
      final original = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8, 23, 30),
      );

      final restored = WellnessEntry.fromJson(
        original.toJson(),
      );

      expect(restored.calendarDate, '2026-12-08');
      expect(restored.toJson(), original.toJson());
    });

    test('Stored calendar date survives timestamp conversion', () {
      final json = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8, 23, 30),
      ).toJson();

      json['entryDate'] = '2026-12-09T09:30:00.000Z';

      final restored = WellnessEntry.fromJson(json);

      expect(restored.calendarDate, '2026-12-08');
      expect(restored.entryDate.day, 9);
    });

    test('Legacy entries derive a calendar date', () {
      final json = WellnessEntry.create(
        entryDate: DateTime(2026, 12, 8),
      ).toJson()
        ..remove('calendarDate');

      final restored = WellnessEntry.fromJson(json);

      expect(restored.calendarDate, '2026-12-08');
    });

    test('Rejects invalid stored calendar dates', () {
      final json = WellnessEntry.create().toJson();

      for (final invalidDate in [
        'invalid',
        '2026-02-30',
        '2026-13-01',
        '2026-1-5',
        '2026-12-08T10:00:00',
      ]) {
        json['calendarDate'] = invalidDate;

        expect(
          () => WellnessEntry.fromJson(json),
          throwsArgumentError,
        );
      }
    });
  });
}
