import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/wellness_entry.dart';

class WellnessCalendarStrip extends StatelessWidget {
  final DateTime selectedDate;
  final Set<String> loggedDates;
  final ValueChanged<DateTime> onDateSelected;

  const WellnessCalendarStrip({
    super.key,
    required this.selectedDate,
    required this.loggedDates,
    required this.onDateSelected,
  });

  DateTime _addDays(DateTime date, int days) {
    return DateTime(
      date.year,
      date.month,
      date.day + days,
    );
  }

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  DateTime get _weekStart {
    return _addDays(
      selectedDate,
      -(selectedDate.weekday - 1),
    );
  }

  void _changeWeek(int direction) {
    final target = _addDays(
      selectedDate,
      direction * 7,
    );

    onDateSelected(
      target.isAfter(_today) ? _today : target,
    );
  }

  Future<void> _openDatePicker(
    BuildContext context,
  ) async {
    final earliest = DateTime(1900);

    final selected = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: selectedDate.isBefore(earliest) ? selectedDate : earliest,
      lastDate: selectedDate.isAfter(_today) ? selectedDate : _today,
    );

    if (selected != null && context.mounted) {
      onDateSelected(selected);
    }
  }

  Widget _buildDay(
    BuildContext context,
    DateTime date,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isSelected = DateUtils.isSameDay(
      date,
      selectedDate,
    );

    final isToday = DateUtils.isSameDay(
      date,
      _today,
    );

    final isFuture = date.isAfter(_today);

    final hasEntries = loggedDates.contains(
      WellnessEntry.calendarDateFor(date),
    );

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        enabled: !isFuture,
        label: '${DateFormat.yMMMMEEEEd().format(date)}'
            '${isToday ? ', today' : ''}'
            '${hasEntries ? ', has wellness entries' : ''}',
        child: ExcludeSemantics(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: isFuture ? null : () => onDateSelected(date),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 10,
              ),
              child: Column(
                children: [
                  Text(
                    DateFormat.E().format(date),
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? colors.primary : colors.surface,
                      border: isToday && !isSelected
                          ? Border.all(
                              color: colors.primary,
                            )
                          : null,
                    ),
                    child: Text(
                      '${date.day}',
                      style: TextStyle(
                        fontWeight: isSelected || isToday
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? colors.onPrimary
                            : isFuture
                                ? colors.onSurface.withValues(alpha: 0.3)
                                : colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasEntries ? colors.primary : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final nextWeek = _addDays(_weekStart, 7);

    return Card(
      color: colors.primaryContainer.withValues(
        alpha: 0.35,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () => _changeWeek(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => _openDatePicker(context),
                    child: Text(
                      DateFormat.yMMMM().format(
                        selectedDate,
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed:
                      nextWeek.isAfter(_today) ? null : () => _changeWeek(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: List.generate(
                7,
                (index) => _buildDay(
                  context,
                  _addDays(_weekStart, index),
                ),
              ),
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat.MMMMEEEEd().format(
                      selectedDate,
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => onDateSelected(_today),
                  child: const Text('Today'),
                ),
              ],
            ),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Contains wellness entries',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
