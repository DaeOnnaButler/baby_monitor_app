import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/baby_profile.dart';
import '../models/pregnancy_profile.dart';
import '../models/pregnancy_status.dart';
import '../models/patient_profile.dart';
import '../models/pregnancy_storage_state.dart';

class PregnancyStorageService {
  // ---------------------------------------------
  // Shared service instance
  // ---------------------------------------------

  static final PregnancyStorageService _instance =
      PregnancyStorageService._internal();

  factory PregnancyStorageService() => _instance;

  PregnancyStorageService._internal({
    Future<Directory> Function()? appDirectoryProvider,
  }) : _appDirectoryProvider =
            appDirectoryProvider ?? getApplicationSupportDirectory;

  // Allows automated tests to use isolated storage
  // instead of actual patient information.

  @visibleForTesting
  PregnancyStorageService.forTesting(Directory appDirectory)
      : this._internal(
          appDirectoryProvider: () async => appDirectory,
        );

  final Future<Directory> Function() _appDirectoryProvider;

  static const int schemaVersion = 1;

  // ---------------------------------------------
  // Observable pregnancy storage state
  // ---------------------------------------------

  final ValueNotifier<PregnancyStorageState> _stateNotifier =
      ValueNotifier<PregnancyStorageState>(
    PregnancyStorageState(),
  );

  ValueListenable<PregnancyStorageState> get stateNotifier => _stateNotifier;

  PregnancyStorageState get state => _stateNotifier.value;

  bool get isLoaded => state.isLoaded;

  bool get legacyMigrationCompleted => state.legacyMigrationCompleted;

  List<PregnancyProfile> get pregnancies => state.pregnancies;

  String? get currentPregnancyId => state.currentPregnancyId;

  // ---------------------------------------------
  // Serialize storage operations
  // ---------------------------------------------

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

  // ---------------------------------------------
  // Current and historical pregnancies
  // ---------------------------------------------

  PregnancyProfile? get currentPregnancy {
    final id = currentPregnancyId;

    if (id == null) return null;

    return getPregnancyById(id);
  }

  List<PregnancyProfile> get historicalPregnancies => List.unmodifiable(
        pregnancies.where(
          (pregnancy) => pregnancy.isHistorical,
        ),
      );

  PregnancyProfile? getPregnancyById(String id) {
    for (final pregnancy in pregnancies) {
      if (pregnancy.id == id) {
        return pregnancy;
      }
    }

    return null;
  }

  PregnancyProfile _requirePregnancy(String id) {
    final pregnancy = getPregnancyById(id);

    if (pregnancy == null) {
      throw StateError(
        'Pregnancy profile not found.',
      );
    }

    return pregnancy;
  }

  // ---------------------------------------------
  // Locate storage
  // ---------------------------------------------

  Future<Directory> _getPregnancyDirectory() async {
    final appDirectory = await _appDirectoryProvider();

    final directory = Directory(
      '${appDirectory.path}/soundscope_pregnancies',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File> _getPregnancyFile() async {
    final directory = await _getPregnancyDirectory();

    return File(
      '${directory.path}/pregnancies.json',
    );
  }

  // ---------------------------------------------
  // Validate stored information
  // ---------------------------------------------

  void _validateState(
    List<PregnancyProfile> profiles,
    String? selectedId,
  ) {
    final ids = profiles.map((pregnancy) => pregnancy.id).toSet();

    if (ids.length != profiles.length) {
      throw StateError(
        'Duplicate pregnancy identifiers.',
      );
    }

    final babyIds = <String>{};

    for (final pregnancy in profiles) {
      for (final baby in pregnancy.babies) {
        if (!babyIds.add(baby.id)) {
          throw StateError(
            'Duplicate baby identifiers.',
          );
        }
      }
    }

    final ongoing =
        profiles.where((pregnancy) => !pregnancy.isHistorical).toList();

    if (ongoing.length > 1) {
      throw StateError(
        'Only one ongoing pregnancy is supported.',
      );
    }

    if (ongoing.isEmpty && selectedId != null) {
      throw StateError(
        'No ongoing pregnancy is available.',
      );
    }

    if (ongoing.isNotEmpty && ongoing.first.id != selectedId) {
      throw StateError(
        'Invalid current pregnancy selection.',
      );
    }
  }

  // ---------------------------------------------
  // Publish successfully loaded or saved state
  // ---------------------------------------------

  void _publish(
    List<PregnancyProfile> profiles,
    String? selectedId, {
    required bool migrationCompleted,
  }) {
    _stateNotifier.value = PregnancyStorageState(
      pregnancies: profiles,
      currentPregnancyId: selectedId,
      isLoaded: true,
      legacyMigrationCompleted: migrationCompleted,
    );
  }

  // ---------------------------------------------
  // Load pregnancies
  // ---------------------------------------------

  Future<List<PregnancyProfile>> loadPregnancies({
    bool forceReload = false,
  }) {
    return _enqueue(
      () => _loadInternal(forceReload: forceReload),
    );
  }

  Future<List<PregnancyProfile>> _loadInternal({
    bool forceReload = false,
  }) async {
    if (isLoaded && !forceReload) {
      return pregnancies;
    }

    // Do not expose stale pregnancy information
    // while reloading storage.

    _stateNotifier.value = PregnancyStorageState();

    final file = await _getPregnancyFile();

    if (!await file.exists()) {
      final temporaryFile = File(
        '${file.path}.tmp',
      );

      if (await temporaryFile.exists()) {
        throw StateError(
          'An unfinished pregnancy save requires recovery.',
        );
      }

      _publish(
        const [],
        null,
        migrationCompleted: false,
      );

      return pregnancies;
    }

    final contents = await file.readAsString();

    final decoded = jsonDecode(contents) as Map<String, dynamic>;

    if (decoded['schemaVersion'] != schemaVersion) {
      throw StateError(
        'Unsupported pregnancy storage version.',
      );
    }

    final storedPregnancies = decoded['pregnancies'] as List<dynamic>;

    final profiles = storedPregnancies
        .map(
          (item) => PregnancyProfile.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    final selectedId = decoded['currentPregnancyId'] as String?;

    _validateState(profiles, selectedId);

    final migrationCompleted =
        decoded['legacyMigrationCompleted'] as bool? ?? false;

    _publish(
      profiles,
      selectedId,
      migrationCompleted: migrationCompleted,
    );

    return pregnancies;
  }

  // ---------------------------------------------
  // Save pregnancy information
  // ---------------------------------------------

  Future<void> _saveInternal(
    List<PregnancyProfile> profiles,
    String? selectedId, {
    bool? legacyMigrationCompleted,
  }) async {
    _validateState(profiles, selectedId);

    final file = await _getPregnancyFile();

    final temporaryFile = File(
      '${file.path}.tmp',
    );

    final migrationCompleted =
        legacyMigrationCompleted ?? state.legacyMigrationCompleted;

    final data = {
      'schemaVersion': schemaVersion,
      'legacyMigrationCompleted': migrationCompleted,
      'currentPregnancyId': selectedId,
      'pregnancies': profiles.map((pregnancy) => pregnancy.toJson()).toList(),
    };

    await temporaryFile.writeAsString(
      jsonEncode(data),
      flush: true,
    );

    await temporaryFile.rename(file.path);

    _publish(
      profiles,
      selectedId,
      migrationCompleted: migrationCompleted,
    );
  }

  // ---------------------------------------------
  // Create a new pregnancy
  // ---------------------------------------------

  Future<PregnancyProfile> createPregnancy({
    String name = '',
    DateTime? dueDate,
    int? expectedBabyCount,
    bool archiveCurrentPregnancy = false,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final profiles = List<PregnancyProfile>.from(pregnancies);

      final existing = currentPregnancy;

      if (existing != null) {
        if (!archiveCurrentPregnancy) {
          throw StateError(
            'Archive the current pregnancy before '
            'starting a new one.',
          );
        }

        final index = profiles.indexWhere(
          (pregnancy) => pregnancy.id == existing.id,
        );

        profiles[index] = existing.copyWith(
          status: PregnancyStatus.archived,
        );
      }

      final pregnancy = PregnancyProfile.create(
        name: name,
        dueDate: dueDate,
        expectedBabyCount: expectedBabyCount,
      );

      profiles.add(pregnancy);

      await _saveInternal(
        profiles,
        pregnancy.id,
      );

      return pregnancy;
    });
  }

  // ---------------------------------------------
  // Update pregnancy information
  // ---------------------------------------------

  Future<PregnancyProfile> updatePregnancy(
    String pregnancyId, {
    String? name,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final existing = _requirePregnancy(pregnancyId);

      final updated = existing.copyWith(
        name: name,
        dueDate: dueDate,
        clearDueDate: clearDueDate,
      );

      await _replacePregnancy(updated);

      return updated;
    });
  }

  // ---------------------------------------------
  // Replace an existing pregnancy record
  // ---------------------------------------------

  Future<void> _replacePregnancy(
    PregnancyProfile updated,
  ) async {
    final profiles = List<PregnancyProfile>.from(pregnancies);

    final index = profiles.indexWhere(
      (pregnancy) => pregnancy.id == updated.id,
    );

    if (index == -1) {
      throw StateError(
        'Pregnancy profile not found.',
      );
    }

    profiles[index] = updated;

    final selectedId = updated.isHistorical && currentPregnancyId == updated.id
        ? null
        : currentPregnancyId;

    await _saveInternal(
      profiles,
      selectedId,
    );
  }

  // ---------------------------------------------
  // Pause pregnancy updates
  // ---------------------------------------------

  Future<void> pausePregnancy(
    String pregnancyId,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      if (pregnancy.status != PregnancyStatus.active) {
        throw StateError(
          'Only an active pregnancy can be paused.',
        );
      }

      await _replacePregnancy(
        pregnancy.copyWith(
          status: PregnancyStatus.paused,
        ),
      );
    });
  }

  // ---------------------------------------------
  // Resume pregnancy updates
  // ---------------------------------------------

  Future<void> resumePregnancy(
    String pregnancyId,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      if (pregnancy.status != PregnancyStatus.paused) {
        throw StateError(
          'Only a paused pregnancy can be resumed.',
        );
      }

      await _replacePregnancy(
        pregnancy.copyWith(
          status: PregnancyStatus.active,
        ),
      );
    });
  }

  // ---------------------------------------------
  // Archive without deleting information
  // ---------------------------------------------

  Future<void> archivePregnancy(
    String pregnancyId,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      // Completed and archived pregnancies are
      // already part of pregnancy history.

      if (pregnancy.isHistorical) {
        return;
      }

      await _replacePregnancy(
        pregnancy.copyWith(
          status: PregnancyStatus.archived,
        ),
      );
    });
  }

  // ---------------------------------------------
  // Complete a pregnancy
  // ---------------------------------------------

  Future<void> completePregnancy(
    String pregnancyId, {
    DateTime? endedAt,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      if (pregnancy.isHistorical) {
        throw StateError(
          'This pregnancy is already historical.',
        );
      }

      await _replacePregnancy(
        pregnancy.copyWith(
          status: PregnancyStatus.completed,
          endedAt: endedAt,
        ),
      );
    });
  }

  // ---------------------------------------------
  // Restore an archived or completed pregnancy
  // ---------------------------------------------

  Future<PregnancyProfile> restorePregnancy(
    String pregnancyId, {
    bool archiveCurrentPregnancy = false,
    String? expectedCurrentPregnancyId,
    bool reopenCompletedPregnancy = false,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      if (!pregnancy.isHistorical) {
        throw StateError(
          'Only archived or completed pregnancies '
          'can be restored.',
        );
      }

      if ((pregnancy.status == PregnancyStatus.completed ||
              pregnancy.endedAt != null) &&
          !reopenCompletedPregnancy) {
        throw StateError(
          'Reopening a completed pregnancy '
          'requires explicit confirmation.',
        );
      }

      final existing = currentPregnancy;

      if (existing?.id != expectedCurrentPregnancyId) {
        throw StateError(
          'The current pregnancy has changed. '
          'Please review your selection and try again.',
        );
      }

      if (existing != null && !archiveCurrentPregnancy) {
        throw StateError(
          'Archive the current pregnancy before '
          'restoring another pregnancy.',
        );
      }

      final profiles = List<PregnancyProfile>.from(
        pregnancies,
      );

      // Preserve the existing current pregnancy.

      if (existing != null) {
        final currentIndex = profiles.indexWhere(
          (item) => item.id == existing.id,
        );

        profiles[currentIndex] = existing.copyWith(
          status: PregnancyStatus.archived,
        );
      }

      // Restore the selected pregnancy without
      // generating new pregnancy or baby identifiers.

      final restored = pregnancy.copyWith(
        status: PregnancyStatus.paused,
        clearEndedAt: true,
      );

      final restoredIndex = profiles.indexWhere(
        (item) => item.id == pregnancyId,
      );

      profiles[restoredIndex] = restored;

      // Save both changes together so that only
      // one ongoing pregnancy exists at a time.

      await _saveInternal(
        profiles,
        restored.id,
      );

      return restored;
    });
  }

  // ---------------------------------------------
  // Update expected number of babies
  // ---------------------------------------------

  Future<PregnancyProfile> updateExpectedBabyCount(
    String pregnancyId,
    int? count,
  ) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      if (pregnancy.isHistorical) {
        throw StateError(
          'Cannot change the expected baby count '
          'of an archived or completed pregnancy.',
        );
      }

      if (count != null && count < 1) {
        throw ArgumentError(
          'Invalid expected baby count.',
        );
      }

      final babies = List<BabyProfile>.from(pregnancy.babies);

      final activeCount = babies.where((baby) => !baby.isArchived).length;

      // Prevent accidental removal of existing
      // baby profiles and associated memories.

      if (count != null && count < activeCount) {
        throw StateError(
          'Select which baby profiles to archive '
          'before reducing the expected count.',
        );
      }

      // Add additional babies while preserving
      // the identifiers of existing baby profiles.

      if (count != null) {
        final additionalBabies = count - activeCount;

        for (var i = 0; i < additionalBabies; i++) {
          babies.add(
            BabyProfile.create(
              pregnancyId: pregnancy.id,
              label: PregnancyProfile.defaultBabyLabel(
                babies.length,
              ),
            ),
          );
        }
      }

      final updated = pregnancy.copyWith(
        expectedBabyCount: count,
        clearExpectedBabyCount: count == null,
        babies: babies,
      );

      await _replacePregnancy(updated);

      return updated;
    });
  }

  // ---------------------------------------------
  // Update individual baby information
  // ---------------------------------------------

  Future<BabyProfile> updateBaby({
    required String pregnancyId,
    required String babyId,
    String? nickname,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      final babies = List<BabyProfile>.from(pregnancy.babies);

      final index = babies.indexWhere(
        (baby) => baby.id == babyId,
      );

      if (index == -1) {
        throw StateError(
          'Baby profile not found.',
        );
      }

      final updatedBaby = babies[index].copyWith(
        nickname: nickname?.trim(),
      );

      babies[index] = updatedBaby;

      await _replacePregnancy(
        pregnancy.copyWith(
          babies: babies,
        ),
      );

      return updatedBaby;
    });
  }

  // ---------------------------------------------
  // Archive individual baby information
  // ---------------------------------------------

  Future<void> archiveBaby({
    required String pregnancyId,
    required String babyId,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      final pregnancy = _requirePregnancy(pregnancyId);

      final babies = List<BabyProfile>.from(
        pregnancy.babies,
      );

      final index = babies.indexWhere(
        (baby) => baby.id == babyId,
      );

      if (index == -1) {
        throw StateError(
          'Baby profile not found.',
        );
      }

      if (babies[index].isArchived) {
        return;
      }

      babies[index] = babies[index].copyWith(
        isArchived: true,
      );

      // Archiving a personal baby profile does not
      // change the expected number of babies.

      await _replacePregnancy(
        pregnancy.copyWith(
          babies: babies,
        ),
      );
    });
  }

  // ---------------------------------------------
  // Migrate legacy pregnancy information
  // ---------------------------------------------

  Future<PregnancyProfile?> migrateLegacyProfile(
    PatientProfile legacyProfile, {
    bool pauseUpdates = false,
  }) {
    return _enqueue(() async {
      await _loadInternal();

      // Prevent repeated migration.

      if (legacyMigrationCompleted) {
        return null;
      }

      // Do not overwrite existing pregnancy history.

      if (pregnancies.isNotEmpty) {
        throw StateError(
          'Existing pregnancy records require '
          'migration review.',
        );
      }

      final hasPregnancyInformation = legacyProfile.dueDate != null ||
          legacyProfile.babyNickname.trim().isNotEmpty;

      // An empty legacy pregnancy does not need
      // a new pregnancy record.

      if (!hasPregnancyInformation) {
        await _saveInternal(
          pregnancies,
          currentPregnancyId,
          legacyMigrationCompleted: true,
        );

        return null;
      }

      var pregnancy = PregnancyProfile.create(
        dueDate: legacyProfile.dueDate,
        expectedBabyCount: null,
      );

      // Preserve the existing nickname without
      // assuming the pregnancy is a singleton.

      if (legacyProfile.babyNickname.trim().isNotEmpty) {
        final baby = BabyProfile.create(
          pregnancyId: pregnancy.id,
          label: 'Baby A',
          nickname: legacyProfile.babyNickname.trim(),
        );

        pregnancy = pregnancy.copyWith(
          babies: [baby],
        );
      }

      // Keep migrated pregnancy updates paused
      // until the user reviews the information.

      pregnancy = pregnancy.copyWith(
        status: PregnancyStatus.paused,
      );

      await _saveInternal(
        [pregnancy],
        pregnancy.id,
        legacyMigrationCompleted: true,
      );

      return pregnancy;
    });
  }
}
