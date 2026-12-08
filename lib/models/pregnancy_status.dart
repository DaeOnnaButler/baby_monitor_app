enum PregnancyStatus {
  active,
  paused,
  completed,
  archived,
}

extension PregnancyStatusExtension on PregnancyStatus {
  String get label {
    switch (this) {
      case PregnancyStatus.active:
        return 'Active';
      case PregnancyStatus.paused:
        return 'Paused';
      case PregnancyStatus.completed:
        return 'Completed';
      case PregnancyStatus.archived:
        return 'Archived';
    }
  }

  bool get allowsPregnancyUpdates {
    return this == PregnancyStatus.active;
  }

  bool get isHistorical {
    return this == PregnancyStatus.completed ||
        this == PregnancyStatus.archived;
  }
}
