import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';

void main() {
  late Directory tempDirectory;
  late PregnancyStorageService storage;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'soundscope_restoration_test_',
    );

    storage = PregnancyStorageService.forTesting(tempDirectory);

    await storage.loadPregnancies();
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('Pregnancy restoration', () {
    test('Restores an archived pregnancy', () async {
      final pregnancy = await storage.createPregnancy(
        name: 'First Pregnancy',
        expectedBabyCount: 1,
      );

      await storage.archivePregnancy(pregnancy.id);

      final restored = await storage.restorePregnancy(
        pregnancy.id,
      );

      expect(restored.id, pregnancy.id);
      expect(storage.currentPregnancyId, pregnancy.id);
      expect(storage.pregnancies.length, 1);
    });

    test('Restores pregnancy as paused by default', () async {
      final pregnancy = await storage.createPregnancy();

      await storage.archivePregnancy(pregnancy.id);

      final restored = await storage.restorePregnancy(
        pregnancy.id,
      );

      expect(restored.status, PregnancyStatus.paused);
      expect(restored.allowsPregnancyUpdates, isFalse);
    });

    test('Preserves pregnancy information', () async {
      final dueDate = DateTime(2027, 6, 15);

      final pregnancy = await storage.createPregnancy(
        name: 'My Pregnancy',
        dueDate: dueDate,
        expectedBabyCount: 2,
      );

      await storage.archivePregnancy(pregnancy.id);

      final restored = await storage.restorePregnancy(
        pregnancy.id,
      );

      expect(restored.id, pregnancy.id);
      expect(restored.name, pregnancy.name);
      expect(restored.dueDate, dueDate);
      expect(restored.createdAt, pregnancy.createdAt);
      expect(restored.expectedBabyCount, 2);
    });

    test('Preserves baby identifiers and nicknames', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 2,
      );

      final firstBaby = pregnancy.babies[0];
      final secondBaby = pregnancy.babies[1];

      await storage.updateBaby(
        pregnancyId: pregnancy.id,
        babyId: firstBaby.id,
        nickname: 'Peanut',
      );

      await storage.updateBaby(
        pregnancyId: pregnancy.id,
        babyId: secondBaby.id,
        nickname: 'Blueberry',
      );

      await storage.archivePregnancy(pregnancy.id);

      final restored = await storage.restorePregnancy(
        pregnancy.id,
      );

      expect(restored.babies.length, 2);
      expect(restored.babies[0].id, firstBaby.id);
      expect(restored.babies[1].id, secondBaby.id);
      expect(restored.babies[0].nickname, 'Peanut');
      expect(restored.babies[1].nickname, 'Blueberry');
    });

    test('Rejects restoration of an active pregnancy', () async {
      final pregnancy = await storage.createPregnancy();

      await expectLater(
        storage.restorePregnancy(
          pregnancy.id,
          expectedCurrentPregnancyId: pregnancy.id,
        ),
        throwsStateError,
      );

      expect(storage.currentPregnancyId, pregnancy.id);
    });

    test('Requires permission to archive current pregnancy', () async {
      final first = await storage.createPregnancy();

      await storage.archivePregnancy(first.id);

      final second = await storage.createPregnancy();

      await expectLater(
        storage.restorePregnancy(
          first.id,
          expectedCurrentPregnancyId: second.id,
        ),
        throwsStateError,
      );

      expect(storage.currentPregnancyId, second.id);
      expect(storage.pregnancies.length, 2);
    });

    test('Safely switches between pregnancies', () async {
      final first = await storage.createPregnancy(
        name: 'First Pregnancy',
      );

      await storage.archivePregnancy(first.id);

      final second = await storage.createPregnancy(
        name: 'Second Pregnancy',
      );

      await storage.restorePregnancy(
        first.id,
        archiveCurrentPregnancy: true,
        expectedCurrentPregnancyId: second.id,
      );

      expect(storage.currentPregnancyId, first.id);

      expect(
        storage.getPregnancyById(first.id)?.status,
        PregnancyStatus.paused,
      );

      expect(
        storage.getPregnancyById(second.id)?.status,
        PregnancyStatus.archived,
      );

      expect(storage.pregnancies.length, 2);
    });

    test('Rejects stale current pregnancy selection', () async {
      final first = await storage.createPregnancy();

      await storage.archivePregnancy(first.id);

      final second = await storage.createPregnancy();

      await expectLater(
        storage.restorePregnancy(
          first.id,
          archiveCurrentPregnancy: true,
          expectedCurrentPregnancyId: 'outdated-id',
        ),
        throwsStateError,
      );

      expect(storage.currentPregnancyId, second.id);

      expect(
        storage.getPregnancyById(first.id)?.status,
        PregnancyStatus.archived,
      );

      expect(storage.pregnancies.length, 2);
    });

    test('Requires confirmation to reopen completed pregnancy', () async {
      final pregnancy = await storage.createPregnancy();

      await storage.completePregnancy(pregnancy.id);

      await expectLater(
        storage.restorePregnancy(pregnancy.id),
        throwsStateError,
      );

      expect(
        storage.getPregnancyById(pregnancy.id)?.status,
        PregnancyStatus.completed,
      );

      expect(storage.currentPregnancyId, isNull);
    });

    test('Reopens completed pregnancy with confirmation', () async {
      final pregnancy = await storage.createPregnancy();

      await storage.completePregnancy(
        pregnancy.id,
        endedAt: DateTime(2026, 12, 1),
      );

      final restored = await storage.restorePregnancy(
        pregnancy.id,
        reopenCompletedPregnancy: true,
      );

      expect(restored.id, pregnancy.id);
      expect(restored.status, PregnancyStatus.paused);
      expect(restored.endedAt, isNull);
      expect(storage.currentPregnancyId, pregnancy.id);
    });

    test('Archiving completed pregnancy preserves status', () async {
      final pregnancy = await storage.createPregnancy();

      await storage.completePregnancy(pregnancy.id);
      await storage.archivePregnancy(pregnancy.id);

      expect(
        storage.getPregnancyById(pregnancy.id)?.status,
        PregnancyStatus.completed,
      );

      expect(storage.currentPregnancyId, isNull);
    });

    test('Restoration persists after restarting storage', () async {
      final pregnancy = await storage.createPregnancy(
        name: 'Persistent Pregnancy',
        expectedBabyCount: 2,
      );

      await storage.archivePregnancy(pregnancy.id);
      await storage.restorePregnancy(pregnancy.id);

      final restartedStorage =
          PregnancyStorageService.forTesting(tempDirectory);

      await restartedStorage.loadPregnancies();

      expect(
        restartedStorage.currentPregnancyId,
        pregnancy.id,
      );

      expect(
        restartedStorage.currentPregnancy?.status,
        PregnancyStatus.paused,
      );

      expect(
        restartedStorage.currentPregnancy?.babies.length,
        2,
      );

      expect(
        restartedStorage.currentPregnancy?.name,
        'Persistent Pregnancy',
      );

      expect(restartedStorage.pregnancies.length, 1);
    });

    test('Repeated restoration does not create duplicates', () async {
      final pregnancy = await storage.createPregnancy();

      for (var i = 0; i < 3; i++) {
        await storage.archivePregnancy(pregnancy.id);
        await storage.restorePregnancy(pregnancy.id);
      }

      expect(storage.pregnancies.length, 1);
      expect(storage.currentPregnancyId, pregnancy.id);
    });

    test('Switching publishes one consistent storage state', () async {
      final first = await storage.createPregnancy();

      await storage.archivePregnancy(first.id);

      final second = await storage.createPregnancy();

      var notifications = 0;

      void listener() {
        notifications++;
      }

      storage.stateNotifier.addListener(listener);

      try {
        await storage.restorePregnancy(
          first.id,
          archiveCurrentPregnancy: true,
          expectedCurrentPregnancyId: second.id,
        );

        expect(notifications, 1);
        expect(storage.currentPregnancyId, first.id);

        final ongoing = storage.pregnancies.where(
          (pregnancy) => !pregnancy.isHistorical,
        );

        expect(ongoing.length, 1);

        expect(
          storage.getPregnancyById(second.id)?.status,
          PregnancyStatus.archived,
        );
      } finally {
        storage.stateNotifier.removeListener(listener);
      }
    });
  });
}
