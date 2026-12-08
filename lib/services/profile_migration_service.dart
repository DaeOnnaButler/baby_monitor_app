import 'package:flutter/foundation.dart';

import '../models/patient_profile.dart';
import '../models/pregnancy_profile.dart';
import 'profile_storage_service.dart';
import 'pregnancy_storage_service.dart';

enum ProfileMigrationStatus {
  migrated,
  alreadyCompleted,
  noPregnancyInformation,
}

class ProfileMigrationResult {
  final ProfileMigrationStatus status;
  final PregnancyProfile? pregnancy;

  const ProfileMigrationResult({
    required this.status,
    this.pregnancy,
  });

  bool get wasMigrated => status == ProfileMigrationStatus.migrated;
}

class ProfileMigrationService {
  // Shared production instance.

  static final ProfileMigrationService _instance =
      ProfileMigrationService._internal(
    pregnancyStorage: PregnancyStorageService(),
    loadLegacyProfile: () {
      return ProfileStorageService().loadProfile(
        forceReload: true,
      );
    },
  );

  factory ProfileMigrationService() => _instance;

  ProfileMigrationService._internal({
    required PregnancyStorageService pregnancyStorage,
    required Future<PatientProfile> Function() loadLegacyProfile,
  })  : _pregnancyStorage = pregnancyStorage,
        _loadLegacyProfile = loadLegacyProfile;

  // Isolated instance for automated testing.

  @visibleForTesting
  ProfileMigrationService.forTesting({
    required PregnancyStorageService pregnancyStorage,
    required Future<PatientProfile> Function() loadLegacyProfile,
  }) : this._internal(
          pregnancyStorage: pregnancyStorage,
          loadLegacyProfile: loadLegacyProfile,
        );

  final PregnancyStorageService _pregnancyStorage;

  final Future<PatientProfile> Function() _loadLegacyProfile;

  Future<ProfileMigrationResult>? _migrationInProgress;

  // Prevent simultaneous migration attempts.

  Future<ProfileMigrationResult> migrateIfNeeded() async {
    final existingOperation = _migrationInProgress;

    if (existingOperation != null) {
      return existingOperation;
    }

    final operation = _performMigration();

    _migrationInProgress = operation;

    try {
      return await operation;
    } finally {
      _migrationInProgress = null;
    }
  }

  // Perform non-destructive migration.

  Future<ProfileMigrationResult> _performMigration() async {
    await _pregnancyStorage.loadPregnancies();

    if (_pregnancyStorage.legacyMigrationCompleted) {
      return const ProfileMigrationResult(
        status: ProfileMigrationStatus.alreadyCompleted,
      );
    }

    final legacyProfile = await _loadLegacyProfile();

    final migratedPregnancy = await _pregnancyStorage.migrateLegacyProfile(
      legacyProfile,
    );

    if (migratedPregnancy == null) {
      return const ProfileMigrationResult(
        status: ProfileMigrationStatus.noPregnancyInformation,
      );
    }

    return ProfileMigrationResult(
      status: ProfileMigrationStatus.migrated,
      pregnancy: migratedPregnancy,
    );
  }
}
