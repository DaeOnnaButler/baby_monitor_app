import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/patient_profile.dart';

class ProfileStorageService {
  // Shared instance for all SoundScope pages.
  static final ProfileStorageService _instance =
      ProfileStorageService._internal();

  factory ProfileStorageService() => _instance;

  ProfileStorageService._internal();

  final ValueNotifier<PatientProfile> profileNotifier =
      ValueNotifier<PatientProfile>(
    const PatientProfile(),
  );

  PatientProfile get currentProfile => profileNotifier.value;

  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  // ---------------------------------------------
  // Locate the profile storage directory
  // ---------------------------------------------

  Future<Directory> _getProfileDirectory() async {
    final appDirectory = await getApplicationSupportDirectory();

    final directory = Directory(
      '${appDirectory.path}/soundscope_profile',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File> _getProfileFile() async {
    final directory = await _getProfileDirectory();

    return File('${directory.path}/profile.json');
  }

  // ---------------------------------------------
  // Load saved profile
  // ---------------------------------------------

  Future<PatientProfile> loadProfile({
    bool forceReload = false,
  }) async {
    if (_isLoaded && !forceReload) {
      return currentProfile;
    }

    final file = await _getProfileFile();

    if (!await file.exists()) {
      profileNotifier.value = const PatientProfile();
      _isLoaded = true;

      return currentProfile;
    }

    final contents = await file.readAsString();

    final decoded = jsonDecode(contents) as Map<String, dynamic>;

    final profile = PatientProfile.fromJson(decoded);

    profileNotifier.value = profile;
    _isLoaded = true;

    return profile;
  }

  // ---------------------------------------------
  // Save profile information
  // ---------------------------------------------

  Future<void> saveProfile(
    PatientProfile profile,
  ) async {
    final file = await _getProfileFile();

    final temporaryFile = File('${file.path}.tmp');

    await temporaryFile.writeAsString(
      jsonEncode(profile.toJson()),
      flush: true,
    );

    await temporaryFile.rename(file.path);

    profileNotifier.value = profile;
    _isLoaded = true;
  }

  // ---------------------------------------------
  // Remove locally stored profile information
  // ---------------------------------------------

  Future<void> clearProfile() async {
    final file = await _getProfileFile();

    if (await file.exists()) {
      await file.delete();
    }

    final temporaryFile = File('${file.path}.tmp');

    if (await temporaryFile.exists()) {
      await temporaryFile.delete();
    }

    profileNotifier.value = const PatientProfile();
    _isLoaded = true;
  }
}
