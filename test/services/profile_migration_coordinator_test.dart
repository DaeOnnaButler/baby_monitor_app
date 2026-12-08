import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/patient_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/profile_migration_service.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService storage;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_coordinator_test_',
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

  group('ProfileMigrationService', () {
    test('Migrates existing pregnancy information', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => PatientProfile(
          name: 'Test Patient',
          dueDate: DateTime(2027, 5, 15),
          babyNickname: 'Peanut',
        ),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(result.status, ProfileMigrationStatus.migrated);
      expect(result.wasMigrated, isTrue);
      expect(result.pregnancy, isNotNull);
      expect(storage.pregnancies.length, 1);
      expect(storage.legacyMigrationCompleted, isTrue);
    });

    test('Preserves due date and baby nickname', () async {
      final dueDate = DateTime(2027, 6, 20);

      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => PatientProfile(
          dueDate: dueDate,
          babyNickname: 'Little Bean',
        ),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(result.pregnancy?.dueDate, dueDate);
      expect(
        result.pregnancy?.babies.first.nickname,
        'Little Bean',
      );
    });

    test('Does not assume a singleton pregnancy', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(
          babyNickname: 'Peanut',
        ),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(result.pregnancy?.expectedBabyCount, isNull);
      expect(result.pregnancy?.babies.length, 1);
    });

    test('Migrated pregnancy remains paused until review', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => PatientProfile(
          dueDate: DateTime(2027, 5, 15),
        ),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(
        result.pregnancy?.status,
        PregnancyStatus.paused,
      );

      expect(
        result.pregnancy?.allowsPregnancyUpdates,
        isFalse,
      );
    });

    test('Empty profile does not create a pregnancy', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(
        result.status,
        ProfileMigrationStatus.noPregnancyInformation,
      );

      expect(result.pregnancy, isNull);
      expect(storage.pregnancies, isEmpty);
      expect(storage.legacyMigrationCompleted, isTrue);
    });

    test('Personal information alone does not create a pregnancy', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(
          name: 'Test Patient',
          email: 'test@example.com',
        ),
      );

      final result = await coordinator.migrateIfNeeded();

      expect(
        result.status,
        ProfileMigrationStatus.noPregnancyInformation,
      );

      expect(storage.pregnancies, isEmpty);
    });

    test('Repeated migration does not create duplicates', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(
          babyNickname: 'Peanut',
        ),
      );

      final first = await coordinator.migrateIfNeeded();
      final second = await coordinator.migrateIfNeeded();

      expect(first.wasMigrated, isTrue);

      expect(
        second.status,
        ProfileMigrationStatus.alreadyCompleted,
      );

      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancy?.id, first.pregnancy?.id);
    });

    test('Does not reload legacy profile after migration', () async {
      var loadCount = 0;

      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async {
          loadCount++;

          return const PatientProfile(
            babyNickname: 'Peanut',
          );
        },
      );

      await coordinator.migrateIfNeeded();
      await coordinator.migrateIfNeeded();

      expect(loadCount, 1);
    });

    test('Concurrent requests share one migration operation', () async {
      var loadCount = 0;

      final loader = Completer<PatientProfile>();

      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () {
          loadCount++;
          return loader.future;
        },
      );

      final requests = [
        coordinator.migrateIfNeeded(),
        coordinator.migrateIfNeeded(),
        coordinator.migrateIfNeeded(),
      ];

      loader.complete(
        const PatientProfile(
          babyNickname: 'Peanut',
        ),
      );

      final results = await Future.wait(requests);

      expect(loadCount, 1);
      expect(storage.pregnancies.length, 1);

      for (final result in results) {
        expect(result.wasMigrated, isTrue);
        expect(
          result.pregnancy?.id,
          results.first.pregnancy?.id,
        );
      }
    });

    test('Migration status survives a service restart', () async {
      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(
          babyNickname: 'Peanut',
        ),
      );

      final original = await coordinator.migrateIfNeeded();

      final restartedStorage = PregnancyStorageService.forTesting(
        temporaryDirectory,
      );

      final restartedCoordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: restartedStorage,
        loadLegacyProfile: () async {
          throw StateError(
            'Legacy profile should not be loaded again.',
          );
        },
      );

      final result = await restartedCoordinator.migrateIfNeeded();

      expect(
        result.status,
        ProfileMigrationStatus.alreadyCompleted,
      );

      expect(restartedStorage.pregnancies.length, 1);

      expect(
        restartedStorage.currentPregnancy?.id,
        original.pregnancy?.id,
      );
    });

    test('Failed profile loading can be retried', () async {
      var attempts = 0;

      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async {
          attempts++;

          if (attempts == 1) {
            throw StateError('Simulated loading failure.');
          }

          return const PatientProfile(
            babyNickname: 'Peanut',
          );
        },
      );

      await expectLater(
        coordinator.migrateIfNeeded(),
        throwsStateError,
      );

      expect(storage.legacyMigrationCompleted, isFalse);
      expect(storage.pregnancies, isEmpty);

      final result = await coordinator.migrateIfNeeded();

      expect(result.wasMigrated, isTrue);
      expect(attempts, 2);
      expect(storage.pregnancies.length, 1);
    });

    test('Migration cannot overwrite existing pregnancy records', () async {
      final existing = await storage.createPregnancy(
        expectedBabyCount: 2,
      );

      final coordinator = ProfileMigrationService.forTesting(
        pregnancyStorage: storage,
        loadLegacyProfile: () async => const PatientProfile(
          babyNickname: 'Peanut',
        ),
      );

      await expectLater(
        coordinator.migrateIfNeeded(),
        throwsStateError,
      );

      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancy?.id, existing.id);
      expect(storage.currentPregnancy?.expectedBabyCount, 2);
      expect(storage.legacyMigrationCompleted, isFalse);
    });
  });
}
