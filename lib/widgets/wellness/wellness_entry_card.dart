import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/wellness_category.dart';
import '../../models/wellness_entry.dart';

class WellnessEntryCard extends StatelessWidget {
  final WellnessEntry entry;
  final String? pregnancyName;
  final VoidCallback onTap;

  const WellnessEntryCard({
    super.key,
    required this.entry,
    this.pregnancyName,
    required this.onTap,
  });

  List<WellnessCategory> get _categories {
    return [
      if (entry.hasEmotionalWellness) WellnessCategory.emotional,
      if (entry.hasSleepInformation) WellnessCategory.sleep,
      if (entry.hasPhysicalWellness) WellnessCategory.physical,
      if (entry.hasNutritionInformation) WellnessCategory.nutrition,
      if (entry.hasPregnancyObservations) WellnessCategory.pregnancy,
      if (entry.hasJournalEntry) WellnessCategory.journal,
      if (entry.hasAppointmentInformation) WellnessCategory.appointments,
    ];
  }

  String get _title {
    final categories = _categories;

    if (categories.length == 1) {
      return categories.first.title;
    }

    return 'Wellness check-in';
  }

  String get _emoji {
    final categories = _categories;

    if (categories.length == 1) {
      return categories.first.emoji;
    }

    return '💜';
  }

  String get _associationLabel {
    if (entry.isGeneralWellnessEntry) {
      return 'General wellness';
    }

    return pregnancyName ?? 'Associated pregnancy';
  }

  String get _formattedDate {
    final date = DateTime.parse(
      entry.calendarDate,
    );

    return DateFormat.yMMMd().format(date);
  }

  String get _formattedCreationTime {
    return DateFormat.jm().format(
      entry.createdAt.toLocal(),
    );
  }

  String? get _summary {
    final parts = <String>[];

    const moodLabels = [
      'Very low',
      'Low',
      'Okay',
      'Good',
      'Very good',
    ];

    if (entry.mood != null) {
      parts.add(
        'Mood: ${moodLabels[entry.mood! - 1]}',
      );
    }

    if (entry.sleepHours != null) {
      parts.add(
        'Sleep: ${entry.sleepHours} hours',
      );
    }

    if (entry.explicitlyReportedNoSymptoms) {
      parts.add('No symptoms reported');
    } else if (entry.symptoms.isNotEmpty) {
      parts.add(
        '${entry.symptoms.length} '
        '${entry.symptoms.length == 1 ? 'symptom' : 'symptoms'} reported',
      );
    }

    if (entry.activityMinutes != null) {
      parts.add(
        'Activity: ${entry.activityMinutes} min',
      );
    }

    if (entry.waterIntakeMl != null) {
      parts.add(
        'Water: ${entry.waterIntakeMl} mL',
      );
    }

    if (parts.isNotEmpty) {
      return parts.join(' · ');
    }

    final notes = [
      entry.journalEntry,
      entry.physicalNotes,
      entry.nutritionNotes,
      entry.pregnancyObservations,
      entry.movementNotes,
      entry.appointmentNotes,
      entry.providerQuestions,
    ];

    for (final note in notes) {
      if (note.trim().isNotEmpty) {
        return note.trim();
      }
    }

    return null;
  }

  Widget _buildCategoryChip(
    BuildContext context,
    WellnessCategory category,
  ) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${category.emoji} ${category.title}',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final summary = _summary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        _emoji,
                        style: const TextStyle(
                          fontSize: 25,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formattedDate,
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          'Created $_formattedCreationTime',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _categories
                    .map(
                      (category) => _buildCategoryChip(
                        context,
                        category,
                      ),
                    )
                    .toList(),
              ),
              if (summary != null) ...[
                const SizedBox(height: 12),
                Text(
                  summary,
                  style: theme.textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    entry.isGeneralWellnessEntry
                        ? Icons.person_outline
                        : Icons.favorite_border,
                    color: colors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _associationLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
