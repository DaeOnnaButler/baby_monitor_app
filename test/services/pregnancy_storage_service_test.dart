import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService storage;

  // Create isolated storage before each test.
  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_pregnancy_test_',
    );

    storage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );
  });

  // Remove temporary test information afterward.
  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  group('PregnancyStorageService', () {
    // TEST 1
    test('Loads empty storage successfully', () async {
      await storage.loadPregnancies();

      expect(storage.isLoaded, isTrue);
      expect(storage.pregnancies, isEmpty);
      expect(storage.currentPregnancy, isNull);
    });

    // TEST 2
    test('Creates and saves a singleton pregnancy', () async {
      final pregnancy = await storage.createPregnancy(
        name: 'First Pregnancy',
        dueDate: DateTime(2027, 5, 15),
        expectedBabyCount: 1,
      );

      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancyId, pregnancy.id);
      expect(pregnancy.babies.length, 1);
    });

    // TEST 3
    test('Creates and saves a twin pregnancy', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 2,
      );

      expect(pregnancy.babies.length, 2);
      expect(pregnancy.isMultiplePregnancy, isTrue);

      expect(
        pregnancy.babies[0].id,
        isNot(pregnancy.babies[1].id),
      );
    });

    // TEST 4
    test('Supports unknown baby count', () async {
      final pregnancy = await storage.createPregnancy();

      expect(pregnancy.expectedBabyCount, isNull);
      expect(pregnancy.babies, isEmpty);
    });

    // TEST 5
    test(
      'Pregnancy information survives a service restart',
      () async {
        final original = await storage.createPregnancy(
          name: 'My Pregnancy',
          dueDate: DateTime(2027, 5, 15),
          expectedBabyCount: 2,
        );

        final restartedStorage = PregnancyStorageService.forTesting(
          temporaryDirectory,
        );

        await restartedStorage.loadPregnancies();

        final restored = restartedStorage.currentPregnancy!;

        expect(restored.id, original.id);
        expect(restored.name, original.name);
        expect(restored.dueDate, original.dueDate);
        expect(restored.babies.length, 2);

        expect(
          restored.babies.map((baby) => baby.id).toList(),
          original.babies.map((baby) => baby.id).toList(),
        );
      },
    );

    // TEST 6
    test(
      'Prevents replacing an ongoing pregnancy accidentally',
      () async {
        final original = await storage.createPregnancy(
          expectedBabyCount: 1,
        );

        await expectLater(
          storage.createPregnancy(
            expectedBabyCount: 2,
          ),
          throwsStateError,
        );

        expect(storage.pregnancies.length, 1);
        expect(
          storage.currentPregnancyId,
          original.id,
        );
      },
    );

    // TEST 7
    test(
      'Starting a new pregnancy preserves previous history',
      () async {
        final first = await storage.createPregnancy(
          name: 'First Pregnancy',
          expectedBabyCount: 1,
        );

        final second = await storage.createPregnancy(
          name: 'Second Pregnancy',
          expectedBabyCount: 2,
          archiveCurrentPregnancy: true,
        );

        expect(storage.pregnancies.length, 2);
        expect(storage.currentPregnancyId, second.id);
        expect(storage.historicalPregnancies.length, 1);

        final archived = storage.getPregnancyById(first.id)!;

        expect(
          archived.status,
          PregnancyStatus.archived,
        );

        expect(archived.name, first.name);

        expect(
          archived.babies.first.id,
          first.babies.first.id,
        );
      },
    );

    // TEST 8
    test(
      'Updates a due date without changing pregnancy identity',
      () async {
        final original = await storage.createPregnancy(
          dueDate: DateTime(2027, 5, 15),
          expectedBabyCount: 1,
        );

        final updated = await storage.updatePregnancy(
          original.id,
          dueDate: DateTime(2027, 5, 20),
        );

        expect(updated.id, original.id);

        expect(
          updated.dueDate,
          DateTime(2027, 5, 20),
        );

        expect(
          updated.babies.first.id,
          original.babies.first.id,
        );
      },
    );

    // TEST 9
    test(
      'Adds another baby without replacing the original baby',
      () async {
        final original = await storage.createPregnancy(
          expectedBabyCount: 1,
        );

        final originalBabyId = original.babies.first.id;

        final updated = await storage.updateExpectedBabyCount(
          original.id,
          2,
        );

        expect(updated.babies.length, 2);
        expect(updated.expectedBabyCount, 2);

        expect(
          updated.babies.first.id,
          originalBabyId,
        );

        expect(updated.babies[1].label, 'Baby B');
      },
    );

    // TEST 10
    test(
      'Updates individual baby nicknames independently',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 2,
        );

        await storage.updateBaby(
          pregnancyId: pregnancy.id,
          babyId: pregnancy.babies[0].id,
          nickname: 'Peanut',
        );

        await storage.updateBaby(
          pregnancyId: pregnancy.id,
          babyId: pregnancy.babies[1].id,
          nickname: 'Little Bean',
        );

        final updated = storage.currentPregnancy!;

        expect(
          updated.babies[0].nickname,
          'Peanut',
        );

        expect(
          updated.babies[1].nickname,
          'Little Bean',
        );
      },
    );

    // TEST 11
    test(
      'Prevents silently removing baby profiles',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 2,
        );

        await expectLater(
          storage.updateExpectedBabyCount(
            pregnancy.id,
            1,
          ),
          throwsStateError,
        );

        expect(
          storage.currentPregnancy!.babies.length,
          2,
        );
      },
    );

    // TEST 12
    test(
      'Archiving a baby preserves the original baby record',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 2,
        );

        final babyId = pregnancy.babies[1].id;

        await storage.archiveBaby(
          pregnancyId: pregnancy.id,
          babyId: babyId,
        );

        final updated = storage.currentPregnancy!;

        expect(updated.babies.length, 2);
        expect(updated.activeBabies.length, 1);
        expect(updated.babies[1].id, babyId);
        expect(updated.babies[1].isArchived, isTrue);
      },
    );

    // TEST 13
    test(
      'Pauses and resumes pregnancy updates',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 1,
        );

        await storage.pausePregnancy(pregnancy.id);

        expect(
          storage.currentPregnancy!.status,
          PregnancyStatus.paused,
        );

        expect(
          storage.currentPregnancy!.allowsPregnancyUpdates,
          isFalse,
        );

        await storage.resumePregnancy(pregnancy.id);

        expect(
          storage.currentPregnancy!.status,
          PregnancyStatus.active,
        );

        expect(
          storage.currentPregnancyId,
          pregnancy.id,
        );
      },
    );

    // TEST 14
    test(
      'Completing a pregnancy preserves its history',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 1,
        );

        final endDate = DateTime.utc(2027, 5, 15);

        await storage.completePregnancy(
          pregnancy.id,
          endedAt: endDate,
        );

        expect(storage.currentPregnancy, isNull);
        expect(storage.historicalPregnancies.length, 1);

        final completed = storage.getPregnancyById(pregnancy.id)!;

        expect(
          completed.status,
          PregnancyStatus.completed,
        );

        expect(completed.endedAt, endDate);
        expect(completed.babies.length, 1);
      },
    );

    // TEST 15
    test(
      'Concurrent nickname updates do not overwrite each other',
      () async {
        final pregnancy = await storage.createPregnancy(
          expectedBabyCount: 2,
        );

        await Future.wait([
          storage.updateBaby(
            pregnancyId: pregnancy.id,
            babyId: pregnancy.babies[0].id,
            nickname: 'Peanut',
          ),
          storage.updateBaby(
            pregnancyId: pregnancy.id,
            babyId: pregnancy.babies[1].id,
            nickname: 'Little Bean',
          ),
        ]);

        final updated = storage.currentPregnancy!;

        expect(
          updated.babies[0].nickname,
          'Peanut',
        );

        expect(
          updated.babies[1].nickname,
          'Little Bean',
        );
      },
    );

    // TEST 16
    test(
      'Corrupted storage is not silently overwritten',
      () async {
        await storage.createPregnancy(
          expectedBabyCount: 1,
        );

        final file = File(
          '${temporaryDirectory.path}/'
          'soundscope_pregnancies/pregnancies.json',
        );

        await file.writeAsString('invalid JSON');

        await expectLater(
          storage.loadPregnancies(
            forceReload: true,
          ),
          throwsA(isA<FormatException>()),
        );

        expect(storage.isLoaded, isFalse);

        await expectLater(
          storage.createPregnancy(
            expectedBabyCount: 2,
            archiveCurrentPregnancy: true,
          ),
          throwsA(isA<FormatException>()),
        );

        expect(
          await file.readAsString(),
          'invalid JSON',
        );
      },
    );

    // TEST 17
    test(
      'Detects an unfinished initial storage save',
      () async {
        final directory = Directory(
          '${temporaryDirectory.path}/'
          'soundscope_pregnancies',
        );

        await directory.create(recursive: true);

        final temporaryFile = File(
          '${directory.path}/pregnancies.json.tmp',
        );

        await temporaryFile.writeAsString(
          'unfinished save',
        );

        await expectLater(
          storage.loadPregnancies(),
          throwsStateError,
        );

        expect(
          await temporaryFile.exists(),
          isTrue,
        );

        expect(storage.isLoaded, isFalse);
      },
    );
  });
}
