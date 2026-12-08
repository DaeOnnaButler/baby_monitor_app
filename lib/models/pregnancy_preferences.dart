import 'pregnancy_profile.dart';

class PregnancyPreferences {
  final bool showSizeComparisons;
  final bool showDevelopmentInformation;
  final bool showPregnancyProgress;
  final bool showWeeklyKeepsakes;
  final bool pausePregnancyUpdates;

  const PregnancyPreferences({
    this.showSizeComparisons = true,
    this.showDevelopmentInformation = true,
    this.showPregnancyProgress = true,
    this.showWeeklyKeepsakes = true,
    this.pausePregnancyUpdates = false,
  });

  // ---------------------------------------------
  // Display preferences
  // ---------------------------------------------

  bool get displaySizeComparisons =>
      !pausePregnancyUpdates && showSizeComparisons;

  bool get displayDevelopmentInformation =>
      !pausePregnancyUpdates && showDevelopmentInformation;

  bool get displayPregnancyProgress =>
      !pausePregnancyUpdates && showPregnancyProgress;

  bool get displayWeeklyKeepsakes =>
      !pausePregnancyUpdates && showWeeklyKeepsakes;

  // ---------------------------------------------
  // Copy preferences
  // ---------------------------------------------

  PregnancyPreferences copyWith({
    bool? showSizeComparisons,
    bool? showDevelopmentInformation,
    bool? showPregnancyProgress,
    bool? showWeeklyKeepsakes,
    bool? pausePregnancyUpdates,
  }) {
    return PregnancyPreferences(
      showSizeComparisons: showSizeComparisons ?? this.showSizeComparisons,
      showDevelopmentInformation:
          showDevelopmentInformation ?? this.showDevelopmentInformation,
      showPregnancyProgress:
          showPregnancyProgress ?? this.showPregnancyProgress,
      showWeeklyKeepsakes: showWeeklyKeepsakes ?? this.showWeeklyKeepsakes,
      pausePregnancyUpdates:
          pausePregnancyUpdates ?? this.pausePregnancyUpdates,
    );
  }

  // ---------------------------------------------
  // Effective pregnancy preferences
  //
  // Combines saved user preferences with the
  // lifecycle status of the current pregnancy.
  //
  // This does not modify the saved preferences.
  // ---------------------------------------------

  PregnancyPreferences effectiveFor(
    PregnancyProfile? pregnancy,
  ) {
    final shouldPause = pausePregnancyUpdates ||
        (pregnancy != null && !pregnancy.allowsPregnancyUpdates);

    return copyWith(
      pausePregnancyUpdates: shouldPause,
    );
  }

  // ---------------------------------------------
  // Convert preferences to JSON
  // ---------------------------------------------

  Map<String, dynamic> toJson() {
    return {
      'showSizeComparisons': showSizeComparisons,
      'showDevelopmentInformation': showDevelopmentInformation,
      'showPregnancyProgress': showPregnancyProgress,
      'showWeeklyKeepsakes': showWeeklyKeepsakes,
      'pausePregnancyUpdates': pausePregnancyUpdates,
    };
  }

  // ---------------------------------------------
  // Restore preferences from JSON
  // ---------------------------------------------

  factory PregnancyPreferences.fromJson(
    Map<String, dynamic> json,
  ) {
    return PregnancyPreferences(
      showSizeComparisons: json['showSizeComparisons'] as bool? ?? true,
      showDevelopmentInformation:
          json['showDevelopmentInformation'] as bool? ?? true,
      showPregnancyProgress: json['showPregnancyProgress'] as bool? ?? true,
      showWeeklyKeepsakes: json['showWeeklyKeepsakes'] as bool? ?? true,
      pausePregnancyUpdates: json['pausePregnancyUpdates'] as bool? ?? false,
    );
  }
}
