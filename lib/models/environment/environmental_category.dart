enum EnvironmentalCategory {
  acoustic,
  atmospheric,
  particulate,
  chemical,
  physical,
  other,
}

extension EnvironmentalCategoryExtension on EnvironmentalCategory {
  String get label {
    switch (this) {
      case EnvironmentalCategory.acoustic:
        return 'Acoustic environment';
      case EnvironmentalCategory.atmospheric:
        return 'Atmospheric conditions';
      case EnvironmentalCategory.particulate:
        return 'Particulate matter';
      case EnvironmentalCategory.chemical:
        return 'Chemical environment';
      case EnvironmentalCategory.physical:
        return 'Physical environment';
      case EnvironmentalCategory.other:
        return 'Other environmental measurements';
    }
  }
}
