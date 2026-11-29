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

  bool get displaySizeComparisons =>
      !pausePregnancyUpdates && showSizeComparisons;

  bool get displayDevelopmentInformation =>
      !pausePregnancyUpdates && showDevelopmentInformation;

  bool get displayPregnancyProgress =>
      !pausePregnancyUpdates && showPregnancyProgress;

  bool get displayWeeklyKeepsakes =>
      !pausePregnancyUpdates && showWeeklyKeepsakes;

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

  Map<String, dynamic> toJson() {
    return {
      'showSizeComparisons': showSizeComparisons,
      'showDevelopmentInformation': showDevelopmentInformation,
      'showPregnancyProgress': showPregnancyProgress,
      'showWeeklyKeepsakes': showWeeklyKeepsakes,
      'pausePregnancyUpdates': pausePregnancyUpdates,
    };
  }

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
