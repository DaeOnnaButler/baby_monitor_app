import '../core/utils/pregnancy_calculator.dart';
import '../data/pregnancy_week_data.dart';
import '../models/patient_profile.dart';
import '../models/pregnancy_profile.dart';
import '../models/pregnancy_week.dart';

class PregnancyService {
  static const int maximumTrackingDays = 294;

  // ---------------------------------------------
  // Resolve estimated due date
  //
  // Temporary compatibility with the legacy
  // PatientProfile model during migration.
  // ---------------------------------------------

  static DateTime? _resolveDueDate(Object? source) {
    if (source is PregnancyProfile) {
      return source.dueDate;
    }

    if (source is PatientProfile) {
      return source.dueDate;
    }

    return null;
  }

  // ---------------------------------------------
  // Determine whether updates are allowed
  // ---------------------------------------------

  static bool allowsPregnancyUpdates(Object? source) {
    if (source is PregnancyProfile) {
      return source.allowsPregnancyUpdates;
    }

    if (source is PatientProfile) {
      return source.hasDueDate;
    }

    return false;
  }

  // ---------------------------------------------
  // Validate pregnancy estimate
  // ---------------------------------------------

  static bool hasValidPregnancyEstimate(
    Object? source, {
    DateTime? currentDate,
  }) {
    final dueDate = _resolveDueDate(source);

    if (dueDate == null) return false;

    final days = PregnancyCalculator.gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    return days >= 0 && days <= maximumTrackingDays;
  }

  // ---------------------------------------------
  // Current pregnancy week
  // ---------------------------------------------

  static int? currentWeek(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.pregnancyWeek(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Additional pregnancy days
  // ---------------------------------------------

  static int? currentDay(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.pregnancyDay(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Current trimester
  // ---------------------------------------------

  static int? trimester(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.trimester(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Estimated pregnancy progress
  // ---------------------------------------------

  static double progress(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return 0;
    }

    return PregnancyCalculator.pregnancyProgress(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Days remaining until estimated due date
  // ---------------------------------------------

  static int? daysRemaining(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.daysUntilDueDate(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Formatted gestational age
  // ---------------------------------------------

  static String gestationalAgeLabel(
    Object? source, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      source,
      currentDate: currentDate,
    )) {
      return 'Pregnancy estimate unavailable';
    }

    return PregnancyCalculator.formattedGestationalAge(
      _resolveDueDate(source)!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Formatted trimester
  // ---------------------------------------------

  static String trimesterLabel(int? trimester) {
    switch (trimester) {
      case 1:
        return 'First trimester';

      case 2:
        return 'Second trimester';

      case 3:
        return 'Third trimester';

      default:
        return 'Not available';
    }
  }

  // ---------------------------------------------
  // Current weekly developmental information
  // ---------------------------------------------

  static PregnancyWeek? currentWeekInformation(
    Object? source, {
    DateTime? currentDate,
  }) {
    final week = currentWeek(
      source,
      currentDate: currentDate,
    );

    if (week == null) return null;

    return PregnancyWeekData.getWeek(week);
  }

  // ---------------------------------------------
  // Formatted due date countdown
  // ---------------------------------------------

  static String countdownLabel(
    Object? source, {
    DateTime? currentDate,
  }) {
    final days = daysRemaining(
      source,
      currentDate: currentDate,
    );

    if (days == null) {
      return 'Due date estimate unavailable';
    }

    if (days == 0) {
      return 'Today is your estimated due date';
    }

    final absoluteDays = days.abs();

    final dayLabel = absoluteDays == 1 ? 'day' : 'days';

    if (days < 0) {
      return '$absoluteDays $dayLabel past estimated due date';
    }

    return '$days $dayLabel until estimated due date';
  }

  // ---------------------------------------------
  // Pregnancy display name
  // ---------------------------------------------

  static String pregnancyDisplayName(
    PregnancyProfile? pregnancy,
  ) {
    return pregnancy?.displayName ?? 'My Pregnancy Journey';
  }

  // ---------------------------------------------
  // Baby display name
  //
  // Supports singleton pregnancies, multiple
  // babies, and unknown expected baby counts.
  // ---------------------------------------------

  static String babyDisplayName(Object? source) {
    if (source is PregnancyProfile) {
      final babies = source.activeBabies;

      if (source.isMultiplePregnancy || babies.length > 1) {
        return 'Your babies';
      }

      if (babies.length == 1 && source.expectedBabyCount == 1) {
        return babies.first.hasNickname
            ? babies.first.displayName
            : 'Your baby';
      }

      if (source.expectedBabyCount == 1) {
        return 'Your baby';
      }

      return 'Your pregnancy';
    }

    if (source is PatientProfile) {
      final nickname = source.babyNickname.trim();

      return nickname.isEmpty ? 'Your baby' : nickname;
    }

    return 'Your pregnancy';
  }

  // ---------------------------------------------
  // Expected baby count
  //
  // Null means the expected number is unknown.
  // ---------------------------------------------

  static int? expectedBabyCount(
    PregnancyProfile? pregnancy,
  ) {
    return pregnancy?.expectedBabyCount;
  }

  // ---------------------------------------------
  // Multiple pregnancy
  // ---------------------------------------------

  static bool isMultiplePregnancy(
    PregnancyProfile? pregnancy,
  ) {
    return pregnancy?.isMultiplePregnancy ?? false;
  }

  // ---------------------------------------------
  // Pregnancy plurality label
  // ---------------------------------------------

  static String pluralityLabel(
    PregnancyProfile? pregnancy,
  ) {
    return pregnancy?.pluralityLabel ?? 'Not specified';
  }
}
