import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/pregnancy_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_storage_state.dart';

void main() {
  group('PregnancyStorageState', () {
    test('Initial state contains no pregnancy information', () {
      final state = PregnancyStorageState();

      expect(state.pregnancies, isEmpty);
      expect(state.currentPregnancyId, isNull);
      expect(state.currentPregnancy, isNull);
      expect(state.isLoaded, isFalse);
      expect(state.legacyMigrationCompleted, isFalse);
    });

    test('Loaded empty storage is distinguishable from initial state', () {
      final state = PregnancyStorageState(
        isLoaded: true,
      );

      expect(state.isLoaded, isTrue);
      expect(state.hasCurrentPregnancy, isFalse);
      expect(state.totalPregnancies, 0);
    });

    test('Identifies the current pregnancy correctly', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 1,
      );

      final state = PregnancyStorageState(
        pregnancies: [pregnancy],
        currentPregnancyId: pregnancy.id,
        isLoaded: true,
      );

      expect(state.currentPregnancy?.id, pregnancy.id);
      expect(state.hasCurrentPregnancy, isTrue);
    });

    test('Supports multiple babies in the current pregnancy', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final state = PregnancyStorageState(
        pregnancies: [pregnancy],
        currentPregnancyId: pregnancy.id,
        isLoaded: true,
      );

      expect(state.currentPregnancy?.activeBabyCount, 2);
      expect(state.currentPregnancy?.isMultiplePregnancy, isTrue);
    });

    test('Separates current pregnancy from historical pregnancies', () {
      final previous = PregnancyProfile.create(
        expectedBabyCount: 1,
      ).copyWith(
        status: PregnancyStatus.archived,
      );

      final current = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final state = PregnancyStorageState(
        pregnancies: [previous, current],
        currentPregnancyId: current.id,
        isLoaded: true,
      );

      expect(state.currentPregnancy?.id, current.id);
      expect(state.historicalPregnancies.length, 1);
      expect(state.historicalPregnancies.first.id, previous.id);
      expect(state.totalPregnancies, 2);
      expect(state.hasPregnancyHistory, isTrue);
    });

    test('Recognizes a paused pregnancy as the current pregnancy', () {
      final pregnancy = PregnancyProfile.create().copyWith(
        status: PregnancyStatus.paused,
      );

      final state = PregnancyStorageState(
        pregnancies: [pregnancy],
        currentPregnancyId: pregnancy.id,
        isLoaded: true,
      );

      expect(state.hasCurrentPregnancy, isTrue);
      expect(
        state.currentPregnancy?.status,
        PregnancyStatus.paused,
      );
    });

    test('Supports history without an ongoing pregnancy', () {
      final pregnancy = PregnancyProfile.create().copyWith(
        status: PregnancyStatus.completed,
      );

      final state = PregnancyStorageState(
        pregnancies: [pregnancy],
        isLoaded: true,
      );

      expect(state.currentPregnancy, isNull);
      expect(state.hasCurrentPregnancy, isFalse);
      expect(state.hasPregnancyHistory, isTrue);
    });

    test('Finds pregnancies by their unique identifiers', () {
      final pregnancy = PregnancyProfile.create();

      final state = PregnancyStorageState(
        pregnancies: [pregnancy],
        currentPregnancyId: pregnancy.id,
      );

      expect(
        state.getPregnancyById(pregnancy.id)?.id,
        pregnancy.id,
      );

      expect(
        state.getPregnancyById('unknown-id'),
        isNull,
      );
    });

    test('Pregnancy collection cannot be modified externally', () {
      final state = PregnancyStorageState();

      expect(
        () => state.pregnancies.add(
          PregnancyProfile.create(),
        ),
        throwsUnsupportedError,
      );
    });

    test('Changes to the original list do not alter the state', () {
      final original = <PregnancyProfile>[
        PregnancyProfile.create(),
      ];

      final state = PregnancyStorageState(
        pregnancies: original,
      );

      original.clear();

      expect(state.totalPregnancies, 1);
    });

    test('Preserves completed migration status', () {
      final state = PregnancyStorageState(
        isLoaded: true,
        legacyMigrationCompleted: true,
      );

      expect(state.legacyMigrationCompleted, isTrue);
    });

    test('Archiving a baby does not change the expected baby count', () {
      final pregnancy = PregnancyProfile.create(
        expectedBabyCount: 2,
      );

      final updated = pregnancy.copyWith(
        babies: [
          pregnancy.babies.first,
          pregnancy.babies.last.copyWith(
            isArchived: true,
          ),
        ],
      );

      final state = PregnancyStorageState(
        pregnancies: [updated],
        currentPregnancyId: updated.id,
      );

      expect(state.currentPregnancy?.expectedBabyCount, 2);
      expect(state.currentPregnancy?.activeBabyCount, 1);
      expect(state.currentPregnancy?.babies.length, 2);
    });
  });
}
