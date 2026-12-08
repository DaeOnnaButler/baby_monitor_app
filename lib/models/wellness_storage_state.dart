import 'wellness_entry.dart';

class WellnessStorageState {
  final List<WellnessEntry> entries;
  final bool isLoaded;

  WellnessStorageState({
    List<WellnessEntry> entries = const [],
    this.isLoaded = false,
  }) : entries = List<WellnessEntry>.unmodifiable(entries);

  int get totalEntries => entries.length;

  bool get hasEntries => entries.isNotEmpty;

  List<WellnessEntry> get generalEntries => List.unmodifiable(
        entries.where(
          (entry) => entry.isGeneralWellnessEntry,
        ),
      );

  WellnessEntry? getEntryById(String id) {
    for (final entry in entries) {
      if (entry.id == id) {
        return entry;
      }
    }

    return null;
  }

  List<WellnessEntry> getEntriesForPregnancy(
    String pregnancyId,
  ) {
    return List.unmodifiable(
      entries.where(
        (entry) => entry.belongsToPregnancy(pregnancyId),
      ),
    );
  }

  List<WellnessEntry> getEntriesForDate(
    DateTime date,
  ) {
    final calendarDate = WellnessEntry.calendarDateFor(date);

    return List.unmodifiable(
      entries.where(
        (entry) => entry.calendarDate == calendarDate,
      ),
    );
  }

  List<WellnessEntry> getEntriesForDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = WellnessEntry.calendarDateFor(startDate);
    final end = WellnessEntry.calendarDateFor(endDate);

    if (start.compareTo(end) > 0) {
      throw ArgumentError(
        'Start date cannot be after end date.',
      );
    }

    return List.unmodifiable(
      entries.where(
        (entry) =>
            entry.calendarDate.compareTo(start) >= 0 &&
            entry.calendarDate.compareTo(end) <= 0,
      ),
    );
  }

  List<WellnessEntry> get todayEntries => getEntriesForDate(DateTime.now());

  WellnessEntry? get latestEntry => entries.isEmpty ? null : entries.first;

  int get totalLoggedDays =>
      entries.map((entry) => entry.calendarDate).toSet().length;
}
