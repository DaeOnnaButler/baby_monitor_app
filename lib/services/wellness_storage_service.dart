import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/wellness_entry.dart';
import '../models/wellness_storage_state.dart';
import 'pregnancy_storage_service.dart';

class WellnessStorageService {
  // Shared service instance.

  static final WellnessStorageService _instance =
      WellnessStorageService._internal();

  factory WellnessStorageService() => _instance;

  WellnessStorageService._internal({
    Future<Directory> Function()? appDirectoryProvider,
    PregnancyStorageService? pregnancyStorage,
  })  : _appDirectoryProvider =
            appDirectoryProvider ?? getApplicationSupportDirectory,
        _pregnancyStorage = pregnancyStorage ?? PregnancyStorageService();

  // Isolated storage for automated testing.

  @visibleForTesting
  WellnessStorageService.forTesting({
    required Directory appDirectory,
    required PregnancyStorageService pregnancyStorage,
  }) : this._internal(
          appDirectoryProvider: () async => appDirectory,
          pregnancyStorage: pregnancyStorage,
        );

  final Future<Directory> Function() _appDirectoryProvider;

  final PregnancyStorageService _pregnancyStorage;

  static const int schemaVersion = 1;

  // Observable application state.

  final ValueNotifier<WellnessStorageState> _stateNotifier =
      ValueNotifier<WellnessStorageState>(
    WellnessStorageState(),
  );

  ValueListenable<WellnessStorageState> get stateNotifier => _stateNotifier;

  WellnessStorageState get state => _stateNotifier.value;

  bool get isLoaded => state.isLoaded;

  List<WellnessEntry> get entries => state.entries;

  int get totalEntries => state.totalEntries;

  // Serialize storage operations.

  Future<void> _operationQueue = Future<void>.value();

  Future<T> _enqueue<T>(
    Future<T> Function() operation,
  ) {
    final result = _operationQueue.then(
      (_) => operation(),
    );

    _operationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  // Locate persistent storage.

  Future<Directory> _getWellnessDirectory() async {
    final appDirectory = await _appDirectoryProvider();

    final directory = Directory(
      '${appDirectory.path}/soundscope_wellness',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File> _getWellnessFile() async {
    final directory = await _getWellnessDirectory();

    return File(
      '${directory.path}/wellness_entries.json',
    );
  }

  // Validate stored entries.

  void _validateEntries(
    List<WellnessEntry> entries,
  ) {
    final ids = <String>{};

    for (final entry in entries) {
      if (!ids.add(entry.id)) {
        throw StateError(
          'Duplicate wellness entry identifiers.',
        );
      }

      if (!entry.hasContent) {
        throw StateError(
          'A saved wellness entry must contain information.',
        );
      }
    }
  }

  Future<void> _validatePregnancyAssociation(
    String? pregnancyId,
  ) async {
    if (pregnancyId == null) {
      return;
    }

    await _pregnancyStorage.loadPregnancies();

    final pregnancy = _pregnancyStorage.getPregnancyById(pregnancyId);

    if (pregnancy == null) {
      throw StateError(
        'The selected pregnancy profile does not exist.',
      );
    }

    // Current, paused, completed, and archived
    // pregnancies may all contain wellness entries.
  }

  // Sort entries consistently.

  List<WellnessEntry> _sortEntries(
    List<WellnessEntry> entries,
  ) {
    final sorted = List<WellnessEntry>.from(entries);

    sorted.sort((first, second) {
      final dateComparison = second.calendarDate.compareTo(
        first.calendarDate,
      );

      if (dateComparison != 0) {
        return dateComparison;
      }

      final creationComparison = second.createdAt.compareTo(first.createdAt);

      if (creationComparison != 0) {
        return creationComparison;
      }

      return first.id.compareTo(second.id);
    });

    return sorted;
  }

  // Publish successfully loaded or saved state.

  void _publish(
    List<WellnessEntry> entries,
  ) {
    _stateNotifier.value = WellnessStorageState(
      entries: _sortEntries(entries),
      isLoaded: true,
    );
  }

  // Load wellness entries.

  Future<List<WellnessEntry>> loadEntries({
    bool forceReload = false,
  }) {
    return _enqueue(
      () => _loadInternal(
        forceReload: forceReload,
      ),
    );
  }

  Future<List<WellnessEntry>> _loadInternal({
    bool forceReload = false,
  }) async {
    if (isLoaded && !forceReload) {
      return entries;
    }

    final file = await _getWellnessFile();

    final temporaryFile = File(
      '${file.path}.tmp',
    );

    if (!await file.exists()) {
      if (await temporaryFile.exists()) {
        throw StateError(
          'An unfinished wellness save requires recovery.',
        );
      }

      if (isLoaded && entries.isNotEmpty) {
        throw StateError(
          'The existing wellness storage file is missing.',
        );
      }

      _publish(const []);

      return entries;
    }

    final contents = await file.readAsString();

    final decoded = jsonDecode(contents) as Map<String, dynamic>;

    if (decoded['schemaVersion'] != schemaVersion) {
      throw StateError(
        'Unsupported wellness storage version.',
      );
    }

    final storedEntries = decoded['entries'] as List<dynamic>;

    final loadedEntries = storedEntries
        .map(
          (item) => WellnessEntry.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    _validateEntries(loadedEntries);

    _publish(loadedEntries);

    return entries;
  }

  // Save entries using atomic file replacement.

  Future<void> _saveInternal(
    List<WellnessEntry> updatedEntries,
  ) async {
    _validateEntries(updatedEntries);

    final file = await _getWellnessFile();

    final temporaryFile = File(
      '${file.path}.tmp',
    );

    final sorted = _sortEntries(updatedEntries);

    final data = {
      'schemaVersion': schemaVersion,
      'entries': sorted.map((entry) => entry.toJson()).toList(),
    };

    await temporaryFile.writeAsString(
      jsonEncode(data),
      flush: true,
    );

    await temporaryFile.rename(file.path);

    _publish(sorted);
  }

  // Save a new wellness entry.

  Future<WellnessEntry> saveEntry(
    WellnessEntry entry,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      if (!entry.hasContent) {
        throw ArgumentError(
          'Add some wellness information before saving.',
        );
      }

      if (state.getEntryById(entry.id) != null) {
        throw StateError(
          'This wellness entry already exists. '
          'Use updateEntry to edit it.',
        );
      }

      await _validatePregnancyAssociation(
        entry.pregnancyId,
      );

      final updatedEntries = List<WellnessEntry>.from(entries);

      updatedEntries.add(entry);

      await _saveInternal(updatedEntries);

      return entry;
    });
  }

  // Retrieve an individual wellness entry.

  Future<WellnessEntry?> getEntryById(
    String id,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      return state.getEntryById(id);
    });
  }

  // Retrieve all wellness entries.

  Future<List<WellnessEntry>> getEntries() {
    return loadEntries();
  }

  // Retrieve general wellness entries.

  Future<List<WellnessEntry>> getGeneralEntries() {
    return _enqueue(() async {
      await _loadInternal();

      return state.generalEntries;
    });
  }

  // Retrieve pregnancy-specific entries.

  Future<List<WellnessEntry>> getEntriesForPregnancy(
    String pregnancyId,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      return state.getEntriesForPregnancy(
        pregnancyId,
      );
    });
  }

  // Retrieve entries for a calendar date.

  Future<List<WellnessEntry>> getEntriesForDate(
    DateTime date,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      return state.getEntriesForDate(date);
    });
  }

  // Retrieve entries within an inclusive date range.

  Future<List<WellnessEntry>> getEntriesForDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      return state.getEntriesForDateRange(
        startDate: startDate,
        endDate: endDate,
      );
    });
  }

  Future<List<WellnessEntry>> getTodayEntries() {
    return getEntriesForDate(DateTime.now());
  }

  // Update an existing wellness entry.

  Future<WellnessEntry> updateEntry(
    WellnessEntry updatedEntry, {
    required DateTime expectedUpdatedAt,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final existing = state.getEntryById(updatedEntry.id);

      if (existing == null) {
        throw StateError(
          'Wellness entry not found.',
        );
      }

      if (!existing.updatedAt.isAtSameMomentAs(
        expectedUpdatedAt,
      )) {
        throw StateError(
          'This wellness entry has changed. '
          'Reload it before saving your edits.',
        );
      }

      if (!updatedEntry.createdAt.isAtSameMomentAs(
        existing.createdAt,
      )) {
        throw ArgumentError(
          'The original creation time cannot be changed.',
        );
      }

      if (!updatedEntry.hasContent) {
        throw ArgumentError(
          'A wellness entry must contain information.',
        );
      }

      if (updatedEntry.pregnancyId != existing.pregnancyId) {
        await _validatePregnancyAssociation(
          updatedEntry.pregnancyId,
        );
      }

      // Guarantee that every successful edit receives
      // a newer modification timestamp.

      final now = DateTime.now().toUtc();

      final nextUpdatedAt = now.isAfter(existing.updatedAt)
          ? now
          : existing.updatedAt.add(
              const Duration(microseconds: 1),
            );

      final savedEntry = WellnessEntry.fromJson({
        ...updatedEntry.toJson(),
        'updatedAt': nextUpdatedAt.toIso8601String(),
      });

      final updatedEntries = List<WellnessEntry>.from(entries);

      final index = updatedEntries.indexWhere(
        (entry) => entry.id == savedEntry.id,
      );

      updatedEntries[index] = savedEntry;

      await _saveInternal(updatedEntries);

      return savedEntry;
    });
  }

  // Delete an individual wellness entry.

  Future<void> deleteEntry(
    String entryId, {
    required DateTime expectedUpdatedAt,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final existing = state.getEntryById(entryId);

      if (existing == null) {
        throw StateError(
          'Wellness entry not found.',
        );
      }

      if (!existing.updatedAt.isAtSameMomentAs(
        expectedUpdatedAt,
      )) {
        throw StateError(
          'This wellness entry has changed. '
          'Review it before deleting.',
        );
      }

      final updatedEntries =
          entries.where((entry) => entry.id != entryId).toList();

      await _saveInternal(updatedEntries);
    });
  }
}
