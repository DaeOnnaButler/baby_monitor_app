import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/pregnancy_preferences.dart';

class PregnancyPreferencesService {
  static final PregnancyPreferencesService _instance =
      PregnancyPreferencesService._internal();

  factory PregnancyPreferencesService() => _instance;

  PregnancyPreferencesService._internal();

  final ValueNotifier<PregnancyPreferences> preferencesNotifier =
      ValueNotifier<PregnancyPreferences>(
    const PregnancyPreferences(),
  );

  PregnancyPreferences get currentPreferences => preferencesNotifier.value;

  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  Future<File> _getPreferencesFile() async {
    final appDirectory = await getApplicationSupportDirectory();

    final directory = Directory(
      '${appDirectory.path}/soundscope_settings',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return File(
      '${directory.path}/pregnancy_preferences.json',
    );
  }

  Future<PregnancyPreferences> loadPreferences({
    bool forceReload = false,
  }) async {
    if (_isLoaded && !forceReload) {
      return currentPreferences;
    }

    final file = await _getPreferencesFile();

    if (!await file.exists()) {
      preferencesNotifier.value = const PregnancyPreferences();

      _isLoaded = true;

      return currentPreferences;
    }

    final contents = await file.readAsString();

    final decoded = jsonDecode(contents) as Map<String, dynamic>;

    preferencesNotifier.value = PregnancyPreferences.fromJson(decoded);

    _isLoaded = true;

    return currentPreferences;
  }

  Future<void> savePreferences(
    PregnancyPreferences preferences,
  ) async {
    final file = await _getPreferencesFile();

    final temporaryFile = File('${file.path}.tmp');

    await temporaryFile.writeAsString(
      jsonEncode(preferences.toJson()),
      flush: true,
    );

    await temporaryFile.rename(file.path);

    preferencesNotifier.value = preferences;

    _isLoaded = true;
  }

  Future<void> resetPreferences() async {
    await savePreferences(
      const PregnancyPreferences(),
    );
  }
}
