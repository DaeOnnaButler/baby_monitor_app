class PregnancyCalculator {
  static const int standardPregnancyDays = 280;

  // ---------------------------------------------
  // Normalize calendar dates
  // ---------------------------------------------

  static DateTime _calendarDate(DateTime date) {
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    );
  }

  // ---------------------------------------------
  // Estimated pregnancy start
  // ---------------------------------------------

  static DateTime estimatedPregnancyStart(
    DateTime dueDate,
  ) {
    return _calendarDate(dueDate).subtract(
      const Duration(days: standardPregnancyDays),
    );
  }

  // ---------------------------------------------
  // Estimated gestational age in days
  // ---------------------------------------------

  static int gestationalAgeInDays(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final today = _calendarDate(
      currentDate ?? DateTime.now(),
    );

    final start = estimatedPregnancyStart(dueDate);

    return today.difference(start).inDays;
  }

  // ---------------------------------------------
  // Completed pregnancy weeks
  // ---------------------------------------------

  static int pregnancyWeek(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final days = gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    if (days < 0) return 0;

    return days ~/ 7;
  }

  // ---------------------------------------------
  // Additional days in the current week
  // ---------------------------------------------

  static int pregnancyDay(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final days = gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    if (days < 0) return 0;

    return days % 7;
  }

  // ---------------------------------------------
  // Days until estimated due date
  // ---------------------------------------------

  static int daysUntilDueDate(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final today = _calendarDate(
      currentDate ?? DateTime.now(),
    );

    return _calendarDate(dueDate).difference(today).inDays;
  }

  // ---------------------------------------------
  // Estimated pregnancy progress
  // ---------------------------------------------

  static double pregnancyProgress(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final days = gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    return (days / standardPregnancyDays).clamp(0.0, 1.0).toDouble();
  }

  // ---------------------------------------------
  // Estimated trimester
  // ---------------------------------------------

  static int? trimester(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final days = gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    if (days < 0) return null;

    if (days < 98) return 1;

    if (days < 196) return 2;

    return 3;
  }

  // ---------------------------------------------
  // Formatted gestational age
  // ---------------------------------------------

  static String formattedGestationalAge(
    DateTime dueDate, {
    DateTime? currentDate,
  }) {
    final totalDays = gestationalAgeInDays(
      dueDate,
      currentDate: currentDate,
    );

    if (totalDays < 0) {
      return 'Check estimated due date';
    }

    final weeks = totalDays ~/ 7;
    final days = totalDays % 7;

    final weekLabel = weeks == 1 ? 'week' : 'weeks';
    final dayLabel = days == 1 ? 'day' : 'days';

    return '$weeks $weekLabel, $days $dayLabel';
  }
}
