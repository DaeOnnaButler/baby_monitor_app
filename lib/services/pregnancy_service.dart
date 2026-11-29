import '../core/utils/pregnancy_calculator.dart';
import '../data/pregnancy_week_data.dart';
import '../models/patient_profile.dart';
import '../models/pregnancy_week.dart';

class PregnancyService {
  static const int maximumTrackingDays = 294;

  // ---------------------------------------------
  // Validate pregnancy estimate
  // ---------------------------------------------

  static bool hasValidPregnancyEstimate(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    final dueDate = profile.dueDate;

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
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.pregnancyWeek(
      profile.dueDate!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Additional pregnancy days
  // ---------------------------------------------

  static int? currentDay(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.pregnancyDay(
      profile.dueDate!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Current trimester
  // ---------------------------------------------

  static int? trimester(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.trimester(
      profile.dueDate!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Estimated pregnancy progress
  // ---------------------------------------------

  static double progress(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return 0;
    }

    return PregnancyCalculator.pregnancyProgress(
      profile.dueDate!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Days remaining until estimated due date
  // ---------------------------------------------

  static int? daysRemaining(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return null;
    }

    return PregnancyCalculator.daysUntilDueDate(
      profile.dueDate!,
      currentDate: currentDate,
    );
  }

  // ---------------------------------------------
  // Formatted gestational age
  // ---------------------------------------------

  static String gestationalAgeLabel(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    if (!hasValidPregnancyEstimate(
      profile,
      currentDate: currentDate,
    )) {
      return 'Pregnancy estimate unavailable';
    }

    return PregnancyCalculator.formattedGestationalAge(
      profile.dueDate!,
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
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    final week = currentWeek(
      profile,
      currentDate: currentDate,
    );

    if (week == null) return null;

    return PregnancyWeekData.getWeek(week);
  }

  // ---------------------------------------------
  // Formatted due date countdown
  // ---------------------------------------------

  static String countdownLabel(
    PatientProfile profile, {
    DateTime? currentDate,
  }) {
    final days = daysRemaining(
      profile,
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
}
