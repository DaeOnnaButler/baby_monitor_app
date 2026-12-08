import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/patient_profile.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_status.dart';
import 'package:fetal_monitoring_app_new/models/pregnancy_storage_state.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService storage;
  late List<PregnancyStorageState> snapshots;
  late void Function() listener;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_sync_test_',
    );

    storage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );

    snapshots = [];

    listener = () {
      snapshots.add(storage.stateNotifier.value);
    };

    storage.stateNotifier.addListener(listener);
  });

  tearDown(() async {
    storage.stateNotifier.removeListener(listener);

    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  group('Pregnancy storage synchronization', () {
    test('Loading storage publishes a loaded state', () async {
      await storage.loadPregnancies();

      expect(snapshots, isNotEmpty);
      expect(snapshots.last.isLoaded, isTrue);
      expect(snapshots.last.pregnancies, isEmpty);
    });

    test('Creating a pregnancy publishes the current pregnancy', () async {
      await storage.loadPregnancies();

      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      expect(
        snapshots.last.currentPregnancyId,
        pregnancy.id,
      );

      expect(
        snapshots.last.currentPregnancy?.activeBabyCount,
        1,
      );
    });

    test('Adding another baby publishes the updated baby count', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      final originalBabyId = pregnancy.babies.first.id;

      await storage.updateExpectedBabyCount(
        pregnancy.id,
        2,
      );

      final updated = snapshots.last.currentPregnancy!;

      expect(updated.expectedBabyCount, 2);
      expect(updated.activeBabyCount, 2);
      expect(updated.babies.first.id, originalBabyId);
    });

    test('Changing a nickname publishes the updated baby profile', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 2,
      );

      await storage.updateBaby(
        pregnancyId: pregnancy.id,
        babyId: pregnancy.babies.first.id,
        nickname: 'Peanut',
      );

      expect(
        snapshots.last.currentPregnancy?.babies.first.nickname,
        'Peanut',
      );

      expect(
        snapshots.last.currentPregnancy?.babies.last.nickname,
        isEmpty,
      );
    });

    test('Pausing and resuming publishes updated pregnancy status', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      await storage.pausePregnancy(pregnancy.id);

      expect(
        snapshots.last.currentPregnancy?.status,
        PregnancyStatus.paused,
      );

      await storage.resumePregnancy(pregnancy.id);

      expect(
        snapshots.last.currentPregnancy?.status,
        PregnancyStatus.active,
      );
    });

    test('Starting a new pregnancy publishes one consistent state', () async {
      final previous = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      snapshots.clear();

      final current = await storage.createPregnancy(
        expectedBabyCount: 2,
        archiveCurrentPregnancy: true,
      );

      expect(snapshots.length, 1);

      final state = snapshots.single;

      expect(state.currentPregnancyId, current.id);
      expect(state.totalPregnancies, 2);
      expect(state.historicalPregnancies.length, 1);

      expect(
        state.historicalPregnancies.first.id,
        previous.id,
      );

      expect(
        state.currentPregnancy?.activeBabyCount,
        2,
      );
    });

    test('Completing a pregnancy preserves history in published state',
        () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      await storage.completePregnancy(pregnancy.id);

      final state = snapshots.last;

      expect(state.currentPregnancy, isNull);
      expect(state.currentPregnancyId, isNull);
      expect(state.hasPregnancyHistory, isTrue);

      expect(
        state.historicalPregnancies.first.id,
        pregnancy.id,
      );
    });

    test('Migration publishes pregnancy and migration status together',
        () async {
      await storage.loadPregnancies();

      snapshots.clear();

      final pregnancy = await storage.migrateLegacyProfile(
        const PatientProfile(
          babyNickname: 'Little Bean',
        ),
      );

      expect(snapshots.length, 1);

      final state = snapshots.single;

      expect(state.legacyMigrationCompleted, isTrue);
      expect(state.currentPregnancyId, pregnancy?.id);

      expect(
        state.currentPregnancy?.babies.first.nickname,
        'Little Bean',
      );

      expect(
        state.currentPregnancy?.status,
        PregnancyStatus.paused,
      );
    });

    test('Previous state snapshots remain unchanged after updates', () async {
      final pregnancy = await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      final originalState = snapshots.last;

      await storage.updateExpectedBabyCount(
        pregnancy.id,
        2,
      );

      expect(
        originalState.currentPregnancy?.activeBabyCount,
        1,
      );

      expect(
        snapshots.last.currentPregnancy?.activeBabyCount,
        2,
      );
    });

    test('Rejected operations do not publish misleading updates', () async {
      await storage.createPregnancy(
        expectedBabyCount: 1,
      );

      final originalState = storage.state;

      snapshots.clear();

      await expectLater(
        storage.createPregnancy(
          expectedBabyCount: 2,
        ),
        throwsStateError,
      );

      expect(snapshots, isEmpty);
      expect(storage.state, same(originalState));
    });
  });
}
