import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/wellness_storage_service.dart';

void main() {
  late Directory directory;
  late PregnancyStorageService pregnancyStorage;
  late WellnessStorageService storage;

  WellnessEntry createEntry({
    String? pregnancyId,
    DateTime? date,
    String journal = 'Fictional wellness entry.',
  }) {
    return WellnessEntry.create(
      pregnancyId: pregnancyId,
      entryDate: date,
    ).copyWith(
      journalEntry: journal,
    );
  }

  File storageFile() {
    return File(
      '${directory.path}/soundscope_wellness/wellness_entries.json',
    );
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'soundscope_wellness_test_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      directory,
    );

    storage = WellnessStorageService.forTesting(
      appDirectory: directory,
      pregnancyStorage: pregnancyStorage,
    );
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  group('WellnessStorageService', () {
    test('Initial state is not loaded', () {
      expect(storage.isLoaded, isFalse);
      expect(storage.entries, isEmpty);
      expect(storage.totalEntries, 0);
    });

    test('Loads empty storage successfully', () async {
      final entries = await storage.loadEntries();

      expect(entries, isEmpty);
      expect(storage.isLoaded, isTrue);
      expect(storage.state.hasEntries, isFalse);
    });

    test('Saves a general wellness entry', () async {
      final entry = createEntry();

      final saved = await storage.saveEntry(entry);

      expect(saved.id, entry.id);
      expect(storage.totalEntries, 1);
      expect(saved.isGeneralWellnessEntry, isTrue);
      expect(await storageFile().exists(), isTrue);
    });

    test('Saves a pregnancy-specific entry', () async {
      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final entry = createEntry(
        pregnancyId: pregnancy.id,
      );

      await storage.saveEntry(entry);

      expect(storage.totalEntries, 1);
      expect(
        storage.entries.first.pregnancyId,
        pregnancy.id,
      );
    });

    test('Rejects a nonexistent pregnancy', () async {
      final entry = createEntry(
        pregnancyId: 'nonexistent-pregnancy',
      );

      await expectLater(
        storage.saveEntry(entry),
        throwsStateError,
      );

      expect(storage.totalEntries, 0);
    });

    test('Rejects completely empty entries', () async {
      final entry = WellnessEntry.create();

      await expectLater(
        storage.saveEntry(entry),
        throwsArgumentError,
      );

      expect(storage.totalEntries, 0);
    });

    test('Rejects duplicate entry identifiers', () async {
      final entry = createEntry();

      await storage.saveEntry(entry);

      await expectLater(
        storage.saveEntry(entry),
        throwsStateError,
      );

      expect(storage.totalEntries, 1);
    });

    test('Supports multiple entries on the same day', () async {
      final date = DateTime(2026, 12, 8);

      await storage.saveEntry(
        createEntry(date: date, journal: 'Morning entry.'),
      );

      await storage.saveEntry(
        createEntry(date: date, journal: 'Evening entry.'),
      );

      final entries = await storage.getEntriesForDate(date);

      expect(entries.length, 2);
      expect(storage.state.totalLoggedDays, 1);
    });

    test('Retrieves an individual entry by ID', () async {
      final entry = createEntry();

      await storage.saveEntry(entry);

      final retrieved = await storage.getEntryById(entry.id);

      expect(retrieved, isNotNull);
      expect(retrieved!.toJson(), entry.toJson());
    });

    test('Returns null for an unknown entry ID', () async {
      final entry = await storage.getEntryById(
        'unknown-entry',
      );

      expect(entry, isNull);
    });

    test('Entries survive a service restart', () async {
      final entry = createEntry();

      await storage.saveEntry(entry);

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final entries = await restarted.loadEntries();

      expect(entries.length, 1);
      expect(entries.first.toJson(), entry.toJson());
    });

    test('Preserves all wellness fields after restarting', () async {
      final entry = WellnessEntry.create().copyWith(
        mood: 4,
        stress: 2,
        anxiety: 1,
        sleepHours: 7.5,
        sleepQuality: 4,
        energy: 3,
        symptoms: ['Fatigue'],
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

      await storage.saveEntry(entry);

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final entries = await restarted.loadEntries();

      expect(entries.first.toJson(), entry.toJson());
    });

    test('Preserves explicitly reported no symptoms', () async {
      final entry = WellnessEntry.create().copyWith(
        symptomsReported: true,
      );

      await storage.saveEntry(entry);

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final entries = await restarted.loadEntries();

      expect(
        entries.first.explicitlyReportedNoSymptoms,
        isTrue,
      );

      expect(entries.first.hasContent, isTrue);
    });

    test('Preserves unanswered wellness fields', () async {
      final entry = createEntry();

      await storage.saveEntry(entry);

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final entries = await restarted.loadEntries();
      final restored = entries.first;

      expect(restored.mood, isNull);
      expect(restored.sleepHours, isNull);
      expect(restored.waterIntakeMl, isNull);
      expect(restored.symptomsReported, isFalse);
    });

    test('Filters general wellness entries', () async {
      final pregnancy = await pregnancyStorage.createPregnancy();

      await storage.saveEntry(createEntry());

      await storage.saveEntry(
        createEntry(pregnancyId: pregnancy.id),
      );

      final entries = await storage.getGeneralEntries();

      expect(entries.length, 1);
      expect(entries.first.pregnancyId, isNull);
    });

    test('Filters entries by pregnancy', () async {
      final first = await pregnancyStorage.createPregnancy();

      final second = await pregnancyStorage.createPregnancy(
        archiveCurrentPregnancy: true,
      );

      await storage.saveEntry(
        createEntry(pregnancyId: first.id),
      );

      await storage.saveEntry(
        createEntry(pregnancyId: second.id),
      );

      await storage.saveEntry(createEntry());

      final entries = await storage.getEntriesForPregnancy(
        first.id,
      );

      expect(entries.length, 1);
      expect(entries.first.pregnancyId, first.id);
    });

    test('Filters entries by calendar date', () async {
      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 7)),
      );

      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 8, 23, 30)),
      );

      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 9)),
      );

      final entries = await storage.getEntriesForDate(
        DateTime(2026, 12, 8),
      );

      expect(entries.length, 1);
      expect(entries.first.calendarDate, '2026-12-08');
    });

    test('Filters inclusive date ranges', () async {
      for (var day = 1; day <= 5; day++) {
        await storage.saveEntry(
          createEntry(date: DateTime(2026, 12, day)),
        );
      }

      final entries = await storage.getEntriesForDateRange(
        startDate: DateTime(2026, 12, 2),
        endDate: DateTime(2026, 12, 4),
      );

      expect(entries.length, 3);

      expect(
        entries.map((entry) => entry.calendarDate).toList(),
        [
          '2026-12-04',
          '2026-12-03',
          '2026-12-02',
        ],
      );
    });

    test('Rejects reversed date ranges', () async {
      await expectLater(
        storage.getEntriesForDateRange(
          startDate: DateTime(2026, 12, 10),
          endDate: DateTime(2026, 12, 1),
        ),
        throwsArgumentError,
      );
    });

    test('Sorts entries by calendar date', () async {
      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 1)),
      );

      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 8)),
      );

      await storage.saveEntry(
        createEntry(date: DateTime(2026, 12, 4)),
      );

      expect(
        storage.entries.map((entry) => entry.calendarDate).toList(),
        [
          '2026-12-08',
          '2026-12-04',
          '2026-12-01',
        ],
      );

      expect(
        storage.state.latestEntry!.calendarDate,
        '2026-12-08',
      );
    });

    test('Retrieves entries logged today', () async {
      await storage.saveEntry(
        createEntry(date: DateTime.now()),
      );

      await storage.saveEntry(
        createEntry(
          date: DateTime.now().subtract(
            const Duration(days: 2),
          ),
        ),
      );

      final entries = await storage.getTodayEntries();

      expect(entries.length, 1);
    });

    test('Updates an existing entry', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      final updated = await storage.updateEntry(
        original.copyWith(
          mood: 5,
          journalEntry: 'Updated journal.',
        ),
        expectedUpdatedAt: original.updatedAt,
      );

      expect(updated.id, original.id);
      expect(updated.createdAt, original.createdAt);
      expect(updated.mood, 5);
      expect(updated.journalEntry, 'Updated journal.');
      expect(
        updated.updatedAt.isAfter(original.updatedAt),
        isTrue,
      );
      expect(storage.totalEntries, 1);
    });

    test('Updated entries survive a service restart', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      final updated = await storage.updateEntry(
        original.copyWith(mood: 5),
        expectedUpdatedAt: original.updatedAt,
      );

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      final entries = await restarted.loadEntries();

      expect(entries.first.toJson(), updated.toJson());
    });

    test('Rejects updates to nonexistent entries', () async {
      final entry = createEntry();

      await expectLater(
        storage.updateEntry(
          entry,
          expectedUpdatedAt: entry.updatedAt,
        ),
        throwsStateError,
      );
    });

    test('Rejects stale edits', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      await storage.updateEntry(
        original.copyWith(mood: 4),
        expectedUpdatedAt: original.updatedAt,
      );

      await expectLater(
        storage.updateEntry(
          original.copyWith(mood: 1),
          expectedUpdatedAt: original.updatedAt,
        ),
        throwsStateError,
      );

      final stored = await storage.getEntryById(original.id);

      expect(stored!.mood, 4);
    });

    test('Rejects edits that remove all content', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      await expectLater(
        storage.updateEntry(
          original.copyWith(journalEntry: ''),
          expectedUpdatedAt: original.updatedAt,
        ),
        throwsArgumentError,
      );

      expect(storage.entries.first.hasContent, isTrue);
    });

    test('Allows pregnancy reassignment', () async {
      final first = await pregnancyStorage.createPregnancy();

      final second = await pregnancyStorage.createPregnancy(
        archiveCurrentPregnancy: true,
      );

      final original = await storage.saveEntry(
        createEntry(pregnancyId: first.id),
      );

      final updated = await storage.updateEntry(
        original.copyWith(pregnancyId: second.id),
        expectedUpdatedAt: original.updatedAt,
      );

      expect(updated.id, original.id);
      expect(updated.pregnancyId, second.id);
      expect(updated.journalEntry, original.journalEntry);
    });

    test('Allows removing pregnancy associations', () async {
      final pregnancy = await pregnancyStorage.createPregnancy();

      final original = await storage.saveEntry(
        createEntry(pregnancyId: pregnancy.id),
      );

      final updated = await storage.updateEntry(
        original.copyWith(clearPregnancy: true),
        expectedUpdatedAt: original.updatedAt,
      );

      expect(updated.pregnancyId, isNull);
      expect(updated.id, original.id);
      expect(updated.journalEntry, original.journalEntry);
    });

    test('Rejects invalid pregnancy reassignment', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      await expectLater(
        storage.updateEntry(
          original.copyWith(
            pregnancyId: 'invalid-pregnancy',
          ),
          expectedUpdatedAt: original.updatedAt,
        ),
        throwsStateError,
      );

      expect(storage.entries.first.pregnancyId, isNull);
    });

    test('Deletes one entry without deleting others', () async {
      final first = await storage.saveEntry(createEntry());
      final second = await storage.saveEntry(createEntry());

      await storage.deleteEntry(
        first.id,
        expectedUpdatedAt: first.updatedAt,
      );

      expect(storage.totalEntries, 1);
      expect(storage.entries.first.id, second.id);
    });

    test('Deletion persists after restarting storage', () async {
      final entry = await storage.saveEntry(createEntry());

      await storage.deleteEntry(
        entry.id,
        expectedUpdatedAt: entry.updatedAt,
      );

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      expect(await restarted.loadEntries(), isEmpty);
    });

    test('Rejects stale deletion requests', () async {
      final original = await storage.saveEntry(
        createEntry(),
      );

      await storage.updateEntry(
        original.copyWith(mood: 4),
        expectedUpdatedAt: original.updatedAt,
      );

      await expectLater(
        storage.deleteEntry(
          original.id,
          expectedUpdatedAt: original.updatedAt,
        ),
        throwsStateError,
      );

      expect(storage.totalEntries, 1);
    });

    test('Preserves entries when pregnancy is archived', () async {
      final pregnancy = await pregnancyStorage.createPregnancy();

      final entry = await storage.saveEntry(
        createEntry(pregnancyId: pregnancy.id),
      );

      await pregnancyStorage.archivePregnancy(
        pregnancy.id,
      );

      final entries = await storage.getEntriesForPregnancy(
        pregnancy.id,
      );

      expect(entries.length, 1);
      expect(entries.first.id, entry.id);
    });

    test('Preserves entries when pregnancy is restored', () async {
      final pregnancy = await pregnancyStorage.createPregnancy();

      final entry = await storage.saveEntry(
        createEntry(pregnancyId: pregnancy.id),
      );

      await pregnancyStorage.archivePregnancy(
        pregnancy.id,
      );

      await pregnancyStorage.restorePregnancy(
        pregnancy.id,
      );

      final entries = await storage.getEntriesForPregnancy(
        pregnancy.id,
      );

      expect(entries.length, 1);
      expect(entries.first.id, entry.id);
    });

    test('Supports entries for completed pregnancies', () async {
      final pregnancy = await pregnancyStorage.createPregnancy();

      await pregnancyStorage.completePregnancy(
        pregnancy.id,
      );

      await storage.saveEntry(
        createEntry(pregnancyId: pregnancy.id),
      );

      expect(storage.totalEntries, 1);
    });

    test('Concurrent saves preserve every entry', () async {
      final entries = List.generate(
        20,
        (index) => createEntry(
          journal: 'Concurrent entry $index.',
        ),
      );

      await Future.wait(
        entries.map(storage.saveEntry),
      );

      expect(storage.totalEntries, 20);

      final ids = storage.entries.map((entry) => entry.id).toSet();

      expect(ids.length, 20);

      final restarted = WellnessStorageService.forTesting(
        appDirectory: directory,
        pregnancyStorage: pregnancyStorage,
      );

      expect(
        (await restarted.loadEntries()).length,
        20,
      );
    });

    test('Operation queue recovers after a rejected save', () async {
      await expectLater(
        storage.saveEntry(WellnessEntry.create()),
        throwsArgumentError,
      );

      await storage.saveEntry(createEntry());

      expect(storage.totalEntries, 1);
    });

    test('Publishes state after a successful save', () async {
      await storage.loadEntries();

      var notifications = 0;

      void listener() {
        notifications++;
      }

      storage.stateNotifier.addListener(listener);

      await storage.saveEntry(createEntry());

      storage.stateNotifier.removeListener(listener);

      expect(notifications, 1);
      expect(storage.state.totalEntries, 1);
    });

    test('Rejected operations do not publish changes', () async {
      await storage.loadEntries();

      var notifications = 0;

      void listener() {
        notifications++;
      }

      storage.stateNotifier.addListener(listener);

      await expectLater(
        storage.saveEntry(WellnessEntry.create()),
        throwsArgumentError,
      );

      storage.stateNotifier.removeListener(listener);

      expect(notifications, 0);
      expect(storage.totalEntries, 0);
    });

    test('Previous state snapshots remain unchanged', () async {
      await storage.loadEntries();

      final previousState = storage.state;

      await storage.saveEntry(createEntry());

      expect(previousState.totalEntries, 0);
      expect(storage.state.totalEntries, 1);
    });

    test('Published entry collections are immutable', () async {
      await storage.saveEntry(createEntry());

      expect(
        () => storage.entries.add(createEntry()),
        throwsUnsupportedError,
      );
    });

    test('Rejects unsupported storage schema versions', () async {
      final file = storageFile();

      await file.parent.create(recursive: true);

      await file.writeAsString(
        jsonEncode({
          'schemaVersion': 999,
          'entries': [],
        }),
      );

      await expectLater(
        storage.loadEntries(),
        throwsStateError,
      );

      expect(storage.isLoaded, isFalse);
    });

    test('Rejects corrupt JSON storage', () async {
      final file = storageFile();

      await file.parent.create(recursive: true);

      await file.writeAsString(
        'This is not valid JSON.',
      );

      await expectLater(
        storage.loadEntries(),
        throwsFormatException,
      );

      expect(storage.isLoaded, isFalse);
    });

    test('Rejects duplicate IDs in stored information', () async {
      final entry = createEntry();
      final file = storageFile();

      await file.parent.create(recursive: true);

      await file.writeAsString(
        jsonEncode({
          'schemaVersion': 1,
          'entries': [
            entry.toJson(),
            entry.toJson(),
          ],
        }),
      );

      await expectLater(
        storage.loadEntries(),
        throwsStateError,
      );
    });

    test('Detects an unfinished initial storage save', () async {
      final file = storageFile();

      await file.parent.create(recursive: true);

      final temporaryFile = File('${file.path}.tmp');

      await temporaryFile.writeAsString(
        'Unfinished save.',
      );

      await expectLater(
        storage.loadEntries(),
        throwsStateError,
      );

      expect(storage.isLoaded, isFalse);
    });

    test('Detects missing previously loaded storage', () async {
      await storage.saveEntry(createEntry());

      await storageFile().delete();

      await expectLater(
        storage.loadEntries(forceReload: true),
        throwsStateError,
      );

      expect(storage.totalEntries, 1);
    });

    test('Successful saves leave no temporary file', () async {
      await storage.saveEntry(createEntry());

      final temporaryFile = File(
        '${storageFile().path}.tmp',
      );

      expect(await temporaryFile.exists(), isFalse);
      expect(await storageFile().exists(), isTrue);
    });
  });
}
