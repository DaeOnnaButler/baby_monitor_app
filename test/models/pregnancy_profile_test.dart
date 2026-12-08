import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/baby_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';

void main() {
  group('PregnancyProfile', () {
    test('Creates a singleton pregnancy', () {
      final pregnancy = PregnancyProfile.create(
        name: 'My First Pregnancy',
        dueDate: DateTime(2027, 5, 15),
        expectedBabyCount: 1,
      );

      expect(pregnancy.id, isNotEmpty);
      expect(pregnancy.expectedBabyCount, 1);
      expect(pregnancy.babies.length, 1);
      expect(pregnancy.isMultiplePregnancy, isFalse);
      expect(pregnancy.isActive, isTrue);
      expect(pregnancy.babies.first.label, 'Baby A');
      expect(
        pregnancy.babies.first.pregnancyId,
        pregnancy.id,
      );
    });

    test('Creates a twin pregnancy', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      expect(pregnancy.expectedBabyCount, 2);
      expect(pregnancy.babies.length, 2);
      expect(pregnancy.isMultiplePregnancy, isTrue);
      expect(pregnancy.babies[0].label, 'Baby A');
      expect(pregnancy.babies[1].label, 'Baby B');

      expect(
        pregnancy.babies[0].id,
        isNot(pregnancy.babies[1].id),
      );
    });

    test('Creates a triplet pregnancy', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 3,
      );

      expect(pregnancy.expectedBabyCount, 3);
      expect(pregnancy.babies.length, 3);
      expect(pregnancy.isMultiplePregnancy, isTrue);

      expect(
        pregnancy.babies.map((baby) => baby.label).toList(),
        ['Baby A', 'Baby B', 'Baby C'],
      );
    });

    test('Supports an unknown number of babies', () {
      final pregnancy = PregnancyProfile.create();

      expect(pregnancy.expectedBabyCount, isNull);
      expect(pregnancy.isPluralityKnown, isFalse);
      expect(pregnancy.babies, isEmpty);
    });

    test('Rejects an invalid expected baby count', () {
      expect(
        () => PregnancyProfile.create(
          expectedBabyCount: 0,
        ),
        throwsArgumentError,
      );
    });

    test('Separate pregnancies have unique identifiers', () {
      final first = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      final second = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      expect(first.id, isNot(second.id));

      expect(
        first.babies.first.id,
        isNot(second.babies.first.id),
      );
    });

    test('Updating a due date preserves pregnancy identity', () {
      final original = PregnancyProfile.create(
        dueDate: DateTime(2027, 5, 15),
        expectedBabyCount: 1,
      );

      final updated = original.copyWith(
        dueDate: DateTime(2027, 5, 20),
      );

      expect(updated.id, original.id);
      expect(updated.dueDate, DateTime(2027, 5, 20));
      expect(original.dueDate, DateTime(2027, 5, 15));

      expect(
        updated.babies.first.id,
        original.babies.first.id,
      );
    });

    test('A due date can be cleared', () {
      final original = PregnancyProfile.create(
        dueDate: DateTime(2027, 5, 15),
      );

      final updated = original.copyWith(
        clearDueDate: true,
      );

      expect(updated.dueDate, isNull);
      expect(updated.hasDueDate, isFalse);
      expect(updated.id, original.id);
    });

    test('Pausing a pregnancy preserves its information', () {
      final original = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final paused = original.copyWith(
        status: PregnancyStatus.paused,
      );

      expect(paused.status, PregnancyStatus.paused);
      expect(paused.allowsPregnancyUpdates, isFalse);
      expect(paused.isHistorical, isFalse);
      expect(paused.id, original.id);
      expect(paused.babies.length, 2);
    });

    test('A paused pregnancy can resume', () {
      final original = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      final paused = original.copyWith(
        status: PregnancyStatus.paused,
      );

      final resumed = paused.copyWith(
        status: PregnancyStatus.active,
      );

      expect(resumed.isActive, isTrue);
      expect(resumed.allowsPregnancyUpdates, isTrue);
      expect(resumed.id, original.id);
    });

    test('Archiving preserves pregnancy and baby identifiers', () {
      final original = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final archived = original.copyWith(
        status: PregnancyStatus.archived,
      );

      expect(archived.isHistorical, isTrue);
      expect(archived.allowsPregnancyUpdates, isFalse);
      expect(archived.id, original.id);

      expect(
        archived.babies.map((baby) => baby.id).toList(),
        original.babies.map((baby) => baby.id).toList(),
      );
    });

    test('Completed pregnancies preserve the end date', () {
      final original = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      final completed = original.copyWith(
        status: PregnancyStatus.completed,
        endedAt: DateTime.utc(2027, 5, 15),
      );

      expect(completed.isHistorical, isTrue);
      expect(completed.endedAt, DateTime.utc(2027, 5, 15));
      expect(completed.id, original.id);
    });

    test('Archived baby profiles remain in pregnancy history', () {
      final original = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final babies = List<BabyProfile>.from(
        original.babies,
      );

      babies[1] = babies[1].copyWith(
        isArchived: true,
      );

      final updated = original.copyWith(
        babies: babies,
      );

      expect(updated.babies.length, 2);
      expect(updated.activeBabies.length, 1);
      expect(updated.babies[1].isArchived, isTrue);
      expect(updated.babies[1].id, original.babies[1].id);
    });

    test('Rejects babies belonging to another pregnancy', () {
      final first = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      final second = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      expect(
        () => first.copyWith(
          babies: [second.babies.first],
        ),
        throwsArgumentError,
      );
    });

    test('Rejects duplicate baby identifiers', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      expect(
        () => pregnancy.copyWith(
          babies: [
            pregnancy.babies.first,
            pregnancy.babies.first,
          ],
        ),
        throwsArgumentError,
      );
    });

    test('Pregnancy profile survives JSON serialization', () {
      final original = PregnancyProfile.create(
        name: 'Twin Pregnancy',
        dueDate: DateTime(2027, 5, 15),
        expectedBabyCount: 2,
      );

      final restored = PregnancyProfile.fromJson(
        original.toJson(),
      );

      expect(restored.id, original.id);
      expect(restored.name, original.name);
      expect(restored.dueDate, original.dueDate);
      expect(restored.status, original.status);
      expect(
        restored.expectedBabyCount,
        original.expectedBabyCount,
      );

      expect(restored.babies.length, 2);

      expect(
        restored.babies.map((baby) => baby.id).toList(),
        original.babies.map((baby) => baby.id).toList(),
      );
    });
  });
}
