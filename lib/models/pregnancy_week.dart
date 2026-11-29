class PregnancyWeek {
  final int week;
  final String sizeComparison;
  final String illustration;
  final String babyDevelopment;
  final String maternalChanges;
  final String wellnessTip;

  const PregnancyWeek({
    required this.week,
    required this.sizeComparison,
    required this.illustration,
    required this.babyDevelopment,
    required this.maternalChanges,
    required this.wellnessTip,
  });

  int get trimester {
    if (week < 14) return 1;
    if (week < 28) return 2;
    return 3;
  }

  String get trimesterLabel {
    switch (trimester) {
      case 1:
        return 'First trimester';
      case 2:
        return 'Second trimester';
      default:
        return 'Third trimester';
    }
  }

  String get title => 'Week $week';
}
