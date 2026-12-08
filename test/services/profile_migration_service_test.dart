import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/patient_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService storage;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_migration_test_',
    );

    storage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  group('Legacy Profile Migration', () {
    // TEST 1
    test('Empty profiles do not create pregnancies', () async {
      const legacyProfile = PatientProfile();

      final result = await storage.migrateLegacyProfile(
        legacyProfile,
      );

      expect(result, isNull);
      expect(storage.pregnancies, isEmpty);
      expect(storage.currentPregnancy, isNull);
      expect(storage.legacyMigrationCompleted, isTrue);
    });

    // TEST 2
    test(
      'Personal information alone does not create a pregnancy',
      () async {
        const legacyProfile = PatientProfile(
          name: 'Test Patient',
          preferredName: 'Test',
          email: 'test@example.com',
          phone: '555-0100',
        );

        final result = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(result, isNull);
        expect(storage.pregnancies, isEmpty);
        expect(storage.legacyMigrationCompleted, isTrue);
      },
    );

    // TEST 3
    test('Migrates an existing due date', () async {
      final dueDate = DateTime(2027, 5, 15);

      final legacyProfile = PatientProfile(
        dueDate: dueDate,
      );

      final migrated = await storage.migrateLegacyProfile(
        legacyProfile,
      );

      expect(migrated, isNotNull);
      expect(migrated!.dueDate, dueDate);
      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancyId, migrated.id);
    });

    // TEST 4
    test('Migrates an existing baby nickname', () async {
      const legacyProfile = PatientProfile(
        babyNickname: 'Peanut',
      );

      final migrated = await storage.migrateLegacyProfile(
        legacyProfile,
      );

      expect(migrated, isNotNull);
      expect(migrated!.babies.length, 1);
      expect(migrated.babies.first.nickname, 'Peanut');
      expect(migrated.babies.first.label, 'Baby A');
      expect(migrated.dueDate, isNull);
    });

    // TEST 5
    test(
      'Preserves both due date and baby nickname',
      () async {
        final dueDate = DateTime(2027, 5, 15);

        final legacyProfile = PatientProfile(
          name: 'Test Patient',
          dueDate: dueDate,
          babyNickname: 'Little Bean',
        );

        final migrated = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(migrated, isNotNull);
        expect(migrated!.dueDate, dueDate);
        expect(migrated.babies.length, 1);

        expect(
          migrated.babies.first.nickname,
          'Little Bean',
        );

        expect(
          migrated.babies.first.pregnancyId,
          migrated.id,
        );

        expect(storage.legacyMigrationCompleted, isTrue);
      },
    );

    // TEST 6
    test(
      'Migration does not assume a singleton pregnancy',
      () async {
        const legacyProfile = PatientProfile(
          babyNickname: 'Peanut',
        );

        final migrated = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(migrated, isNotNull);
        expect(migrated!.expectedBabyCount, isNull);
        expect(migrated.isPluralityKnown, isFalse);
        expect(migrated.babies.length, 1);
      },
    );

    // TEST 7
    test(
      'Migrated pregnancy updates remain paused for review',
      () async {
        final legacyProfile = PatientProfile(
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        );

        final migrated = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(migrated, isNotNull);
        expect(migrated!.status, PregnancyStatus.paused);
        expect(migrated.allowsPregnancyUpdates, isFalse);
        expect(storage.currentPregnancyId, migrated.id);
      },
    );

    // TEST 8
    test('Migration cannot create duplicate pregnancies', () async {
      final legacyProfile = PatientProfile(
        dueDate: DateTime(2027, 5, 15),
        babyNickname: 'Peanut',
      );

      final first = await storage.migrateLegacyProfile(
        legacyProfile,
      );

      final second = await storage.migrateLegacyProfile(
        legacyProfile,
      );

      expect(first, isNotNull);
      expect(second, isNull);
      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancyId, first!.id);
    });

    // TEST 9
    test(
      'Migration survives a service restart',
      () async {
        final legacyProfile = PatientProfile(
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        );

        final original = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        final restartedStorage = PregnancyStorageService.forTesting(
          temporaryDirectory,
        );

        await restartedStorage.loadPregnancies();

        expect(
          restartedStorage.legacyMigrationCompleted,
          isTrue,
        );

        final restored = restartedStorage.currentPregnancy!;

        expect(restored.id, original!.id);
        expect(restored.dueDate, original.dueDate);

        expect(
          restored.babies.first.id,
          original.babies.first.id,
        );

        expect(
          restored.babies.first.nickname,
          'Peanut',
        );

        final repeatedMigration = await restartedStorage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(repeatedMigration, isNull);
        expect(restartedStorage.pregnancies.length, 1);
      },
    );

    // TEST 10
    test(
      'Migration does not overwrite existing pregnancy records',
      () async {
        final existing = await storage.createPregnancy(
          name: 'Existing Pregnancy',
          expectedBabyCount: 2,
        );

        final legacyProfile = PatientProfile(
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        );

        await expectLater(
          storage.migrateLegacyProfile(legacyProfile),
          throwsStateError,
        );

        expect(storage.pregnancies.length, 1);
        expect(storage.currentPregnancyId, existing.id);
        expect(storage.currentPregnancy!.babies.length, 2);
        expect(storage.legacyMigrationCompleted, isFalse);
      },
    );

    // TEST 11
    test(
      'A migrated pregnancy can support additional babies',
      () async {
        final legacyProfile = PatientProfile(
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        );

        final migrated = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        final originalBabyId = migrated!.babies.first.id;

        final updated = await storage.updateExpectedBabyCount(
          migrated.id,
          2,
        );

        expect(updated.expectedBabyCount, 2);
        expect(updated.babies.length, 2);

        expect(
          updated.babies.first.id,
          originalBabyId,
        );

        expect(
          updated.babies.first.nickname,
          'Peanut',
        );

        expect(updated.babies[1].label, 'Baby B');
      },
    );

    // TEST 12
    test(
      'Archived migrated pregnancies are not recreated',
      () async {
        final legacyProfile = PatientProfile(
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        );

        final migrated = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        await storage.archivePregnancy(migrated!.id);

        final repeatedMigration = await storage.migrateLegacyProfile(
          legacyProfile,
        );

        expect(repeatedMigration, isNull);
        expect(storage.currentPregnancy, isNull);
        expect(storage.pregnancies.length, 1);
        expect(storage.historicalPregnancies.length, 1);

        final archived = storage.historicalPregnancies.first;

        expect(archived.id, migrated.id);
        expect(archived.status, PregnancyStatus.archived);

        expect(
          archived.babies.first.id,
          migrated.babies.first.id,
        );

        expect(storage.legacyMigrationCompleted, isTrue);
      },
    );
  });
}
