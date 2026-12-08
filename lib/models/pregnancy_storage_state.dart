import 'pregnancy_profile.dart';

class PregnancyStorageState {
  final List<PregnancyProfile> pregnancies;
  final String? currentPregnancyId;
  final bool isLoaded;
  final bool legacyMigrationCompleted;

  PregnancyStorageState({
    List<PregnancyProfile> pregnancies = const [],
    this.currentPregnancyId,
    this.isLoaded = false,
    this.legacyMigrationCompleted = false,
  }) : pregnancies = List.unmodifiable(pregnancies);

  PregnancyProfile? get currentPregnancy {
    final id = currentPregnancyId;

    if (id == null) return null;

    for (final pregnancy in pregnancies) {
      if (pregnancy.id == id) {
        return pregnancy;
      }
    }

    return null;
  }

  List<PregnancyProfile> get historicalPregnancies => List.unmodifiable(
        pregnancies.where(
          (pregnancy) => pregnancy.isHistorical,
        ),
      );

  bool get hasCurrentPregnancy => currentPregnancy != null;

  bool get hasPregnancyHistory => historicalPregnancies.isNotEmpty;

  int get totalPregnancies => pregnancies.length;

  PregnancyProfile? getPregnancyById(String id) {
    for (final pregnancy in pregnancies) {
      if (pregnancy.id == id) {
        return pregnancy;
      }
    }

    return null;
  }
}
