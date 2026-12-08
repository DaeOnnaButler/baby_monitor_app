import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/wellness_entry.dart';
import '../../models/wellness_category.dart';
import '../../services/wellness_storage_service.dart';
import '../../services/pregnancy_storage_service.dart';
import 'wellness_entry_editor_page.dart';

class WellnessEntryDetailsPage extends StatefulWidget {
  final String entryId;

  const WellnessEntryDetailsPage({
    super.key,
    required this.entryId,
  });

  @override
  State<WellnessEntryDetailsPage> createState() =>
      _WellnessEntryDetailsPageState();
}

class _WellnessEntryDetailsPageState extends State<WellnessEntryDetailsPage> {
  final _storage = WellnessStorageService();
  final _pregnancyStorage = PregnancyStorageService();

  WellnessEntry? _entry;

  bool _isLoading = true;
  bool _hasError = false;
  bool _isBusy = false;

  static const _moodLabels = [
    'Very low',
    'Low',
    'Okay',
    'Good',
    'Very good',
  ];

  static const _intensityLabels = [
    'None',
    'Mild',
    'Moderate',
    'High',
    'Very high',
  ];

  static const _qualityLabels = [
    'Very poor',
    'Poor',
    'Fair',
    'Good',
    'Excellent',
  ];

  static const _levelLabels = [
    'Very low',
    'Low',
    'Moderate',
    'High',
    'Very high',
  ];

  @override
  void initState() {
    super.initState();
    _loadEntry();
  }

  Future<void> _loadEntry() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final entry = await _storage.getEntryById(
        widget.entryId,
      );

      await _pregnancyStorage.loadPregnancies();

      if (!mounted) return;

      setState(() {
        _entry = entry;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _hasError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _ratingLabel(
    int? value,
    List<String> labels,
  ) {
    if (value == null) {
      return 'Not answered';
    }

    if (value < 1 || value > labels.length) {
      return 'Unavailable';
    }

    return labels[value - 1];
  }

  String _numberLabel(
    num? value,
    String unit,
  ) {
    if (value == null) {
      return 'Not answered';
    }

    final formatted = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();

    return '$formatted $unit';
  }

  String _notesLabel(String value) {
    return value.trim().isEmpty ? 'Not answered' : value;
  }

  String _symptomsLabel(WellnessEntry entry) {
    if (!entry.symptomsReported) {
      return 'Not answered';
    }

    if (entry.explicitlyReportedNoSymptoms) {
      return 'No symptoms reported';
    }

    return entry.symptoms.join(', ');
  }

  String _pregnancyLabel(WellnessEntry entry) {
    final pregnancyId = entry.pregnancyId;

    if (pregnancyId == null) {
      return 'General wellness';
    }

    final pregnancy = _pregnancyStorage.getPregnancyById(
      pregnancyId,
    );

    if (pregnancy == null) {
      return 'Associated pregnancy unavailable';
    }

    return pregnancy.isHistorical
        ? '${pregnancy.displayName} · History'
        : pregnancy.displayName;
  }

  int _categoryCount(WellnessEntry entry) {
    return [
      entry.hasEmotionalWellness,
      entry.hasSleepInformation,
      entry.hasPhysicalWellness,
      entry.hasNutritionInformation,
      entry.hasPregnancyObservations,
      entry.hasJournalEntry,
      entry.hasAppointmentInformation,
    ].where((value) => value).length;
  }

  Future<void> _editEntry() async {
    final entry = _entry;

    if (entry == null || _isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final updated = await Navigator.push<WellnessEntry>(
        context,
        MaterialPageRoute(
          builder: (context) => WellnessEntryEditorPage(
            existingEntry: entry,
          ),
        ),
      );

      if (!mounted) return;

      if (updated != null) {
        await _loadEntry();

        if (mounted && !_hasError) {
          _showMessage('Wellness entry updated.');
        }
      }
    } catch (_) {
      _showMessage('Unable to open this entry for editing.');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _deleteEntry() async {
    final entry = _entry;

    if (entry == null || _isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text(
              'Delete wellness entry?',
            ),
            content: const Text(
              'This will permanently delete this '
              'individual wellness entry.\n\n'
              'Your other wellness entries, pregnancy '
              'history, baby profiles and audio memories '
              'will not be affected.\n\n'
              'This action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context, false);
                },
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                ),
                onPressed: () {
                  Navigator.pop(context, true);
                },
                child: const Text('Delete entry'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) return;

      await _storage.deleteEntry(
        entry.id,
        expectedUpdatedAt: entry.updatedAt,
      );

      if (!mounted) return;

      setState(() {
        _isBusy = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pop(context, true);
        }
      });
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to delete this entry. It may have '
        'changed since it was opened. Please try again.',
      );

      await _loadEntry();
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Widget _buildValue(
    String label,
    String value,
  ) {
    final theme = Theme.of(context);

    final unanswered = value == 'Not answered';

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          SelectableText(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: unanswered
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
              fontStyle: unanswered ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required WellnessCategory category,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Text(
                    category.emoji,
                    style: const TextStyle(
                      fontSize: 26,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    category.title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildEmotionalSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.emotional,
      children: [
        _buildValue(
          'Mood',
          _ratingLabel(
            entry.mood,
            _moodLabels,
          ),
        ),
        _buildValue(
          'Stress',
          _ratingLabel(
            entry.stress,
            _intensityLabels,
          ),
        ),
        _buildValue(
          'Anxiety',
          _ratingLabel(
            entry.anxiety,
            _intensityLabels,
          ),
        ),
      ],
    );
  }

  Widget _buildSleepSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.sleep,
      children: [
        _buildValue(
          'Sleep duration',
          _numberLabel(
            entry.sleepHours,
            'hours',
          ),
        ),
        _buildValue(
          'Sleep quality',
          _ratingLabel(
            entry.sleepQuality,
            _qualityLabels,
          ),
        ),
        _buildValue(
          'Energy',
          _ratingLabel(
            entry.energy,
            _levelLabels,
          ),
        ),
      ],
    );
  }

  Widget _buildPhysicalSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.physical,
      children: [
        _buildValue(
          'Symptoms',
          _symptomsLabel(entry),
        ),
        _buildValue(
          'Discomfort',
          _ratingLabel(
            entry.discomfort,
            _intensityLabels,
          ),
        ),
        _buildValue(
          'Activity duration',
          _numberLabel(
            entry.activityMinutes,
            'minutes',
          ),
        ),
        _buildValue(
          'Physical wellness notes',
          _notesLabel(
            entry.physicalNotes,
          ),
        ),
      ],
    );
  }

  Widget _buildNutritionSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.nutrition,
      children: [
        _buildValue(
          'Water intake',
          _numberLabel(
            entry.waterIntakeMl,
            'mL',
          ),
        ),
        _buildValue(
          'Appetite',
          _ratingLabel(
            entry.appetite,
            _levelLabels,
          ),
        ),
        _buildValue(
          'Nutrition notes',
          _notesLabel(
            entry.nutritionNotes,
          ),
        ),
      ],
    );
  }

  Widget _buildPregnancySection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.pregnancy,
      children: [
        _buildValue(
          'Pregnancy observations',
          _notesLabel(
            entry.pregnancyObservations,
          ),
        ),
        _buildValue(
          'Movement observations',
          _notesLabel(
            entry.movementNotes,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'These are personal observations, '
          'not an assessment of fetal health.',
        ),
      ],
    );
  }

  Widget _buildJournalSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.journal,
      children: [
        _buildValue(
          'Journal entry',
          _notesLabel(
            entry.journalEntry,
          ),
        ),
      ],
    );
  }

  Widget _buildAppointmentsSection(
    WellnessEntry entry,
  ) {
    return _buildSection(
      category: WellnessCategory.appointments,
      children: [
        _buildValue(
          'Appointment notes',
          _notesLabel(
            entry.appointmentNotes,
          ),
        ),
        _buildValue(
          'Questions for your provider',
          _notesLabel(
            entry.providerQuestions,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(WellnessEntry entry) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final date = DateTime.parse(
      entry.calendarDate,
    );

    final count = _categoryCount(entry);

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const ExcludeSemantics(
              child: Text(
                '💜',
                style: TextStyle(fontSize: 48),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              DateFormat.yMMMMd().format(date),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              _pregnancyLabel(entry),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onPrimaryContainer,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$count of 7 categories answered',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadata(WellnessEntry entry) {
    final dateFormat = DateFormat.yMMMd().add_jm();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entry information',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildValue(
              'Created',
              dateFormat.format(
                entry.createdAt.toLocal(),
              ),
            ),
            _buildValue(
              'Last updated',
              dateFormat.format(
                entry.updatedAt.toLocal(),
              ),
            ),
            const Divider(),
            const Text(
              'This information is self-reported '
              'and stored locally on this device. '
              'It is not a clinical assessment.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntry(WellnessEntry entry) {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(entry),
          const SizedBox(height: 12),
          if (entry.hasEmotionalWellness) _buildEmotionalSection(entry),
          if (entry.hasSleepInformation) _buildSleepSection(entry),
          if (entry.hasPhysicalWellness) _buildPhysicalSection(entry),
          if (entry.hasNutritionInformation) _buildNutritionSection(entry),
          if (entry.hasPregnancyObservations) _buildPregnancySection(entry),
          if (entry.hasJournalEntry) _buildJournalSection(entry),
          if (entry.hasAppointmentInformation) _buildAppointmentsSection(entry),
          const SizedBox(height: 12),
          _buildMetadata(entry),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isBusy ? null : _editEntry,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit entry'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _isBusy ? null : _deleteEntry,
            style: TextButton.styleFrom(
              foregroundColor: colors.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete entry'),
          ),
          if (_isBusy) ...[
            const SizedBox(height: 16),
            const Center(
              child: CircularProgressIndicator(),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load this wellness entry.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadEntry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingEntry() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              size: 48,
            ),
            SizedBox(height: 16),
            Text(
              'Wellness entry unavailable',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'This entry may have been deleted '
              'or is no longer available.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;

    return PopScope<bool>(
      canPop: !_isBusy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wellness entry'),
          actions: [
            if (!_isLoading && !_hasError && entry != null)
              PopupMenuButton<String>(
                enabled: !_isBusy,
                onSelected: (value) {
                  if (value == 'edit') {
                    _editEntry();
                  } else if (value == 'delete') {
                    _deleteEntry();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(
                        Icons.edit_outlined,
                      ),
                      title: Text('Edit entry'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_outline,
                      ),
                      title: Text('Delete entry'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _hasError
                  ? _buildError()
                  : entry == null
                      ? _buildMissingEntry()
                      : _buildEntry(entry),
        ),
      ),
    );
  }
}
