import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/pregnancy_profile.dart';
import '../../models/wellness_category.dart';
import '../../models/wellness_entry.dart';
import '../../services/pregnancy_storage_service.dart';
import '../../services/wellness_storage_service.dart';
import '../../widgets/wellness/wellness_rating_input.dart';

class WellnessEntryEditorPage extends StatefulWidget {
  final WellnessEntry? existingEntry;
  final DateTime? initialDate;
  final String? initialPregnancyId;
  final WellnessCategory? initialCategory;

  const WellnessEntryEditorPage({
    super.key,
    this.existingEntry,
    this.initialDate,
    this.initialPregnancyId,
    this.initialCategory,
  });

  @override
  State<WellnessEntryEditorPage> createState() =>
      _WellnessEntryEditorPageState();
}

class _WellnessEntryEditorPageState
    extends State<WellnessEntryEditorPage> {
  final _storage = WellnessStorageService();
  final _pregnancyStorage = PregnancyStorageService();

  late WellnessEntry _draft;

  List<PregnancyProfile> _pregnancies = [];

  int _currentStep = 0;

  bool _isLoading = true;
  bool _hasError = false;
  bool _isSaving = false;
  bool _isDirty = false;
  bool _isReviewing = false;
  bool _allowPop = false;

  final _scrollController = ScrollController();

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _sleepHours;
  late final TextEditingController _activityMinutes;
  late final TextEditingController _waterIntake;

  late final TextEditingController _physicalNotes;
  late final TextEditingController _nutritionNotes;
  late final TextEditingController _pregnancyObservations;
  late final TextEditingController _movementNotes;
  late final TextEditingController _journal;
  late final TextEditingController _appointmentNotes;
  late final TextEditingController _providerQuestions;

  static const _symptomOptions = [
    'Nausea',
    'Fatigue',
    'Headache',
    'Back pain',
    'Swelling',
    'Cramping',
    'Dizziness',
    'Heartburn',
    'Constipation',
    'Trouble sleeping',
    'Other',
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

  bool get _isEditing => widget.existingEntry != null;

  WellnessCategory get _category =>
      WellnessCategory.values[_currentStep];

  @override
  void initState() {
    super.initState();

    _draft = widget.existingEntry ??
        WellnessEntry.create(
          pregnancyId: widget.initialPregnancyId,
          entryDate: widget.initialDate,
        );

    _currentStep = widget.initialCategory?.index ?? 0;

    _sleepHours = TextEditingController(
      text: _draft.sleepHours?.toString() ?? '',
    );

    _activityMinutes = TextEditingController(
      text: _draft.activityMinutes?.toString() ?? '',
    );

    _waterIntake = TextEditingController(
      text: _draft.waterIntakeMl?.toString() ?? '',
    );

    _physicalNotes = TextEditingController(
      text: _draft.physicalNotes,
    );

    _nutritionNotes = TextEditingController(
      text: _draft.nutritionNotes,
    );

    _pregnancyObservations = TextEditingController(
      text: _draft.pregnancyObservations,
    );

    _movementNotes = TextEditingController(
      text: _draft.movementNotes,
    );

    _journal = TextEditingController(
      text: _draft.journalEntry,
    );

    _appointmentNotes = TextEditingController(
      text: _draft.appointmentNotes,
    );

    _providerQuestions = TextEditingController(
      text: _draft.providerQuestions,
    );

    _loadPregnancies();
  }

  @override
  void dispose() {
    _scrollController.dispose();

    _sleepHours.dispose();
    _activityMinutes.dispose();
    _waterIntake.dispose();

    _physicalNotes.dispose();
    _nutritionNotes.dispose();
    _pregnancyObservations.dispose();
    _movementNotes.dispose();
    _journal.dispose();
    _appointmentNotes.dispose();
    _providerQuestions.dispose();

    super.dispose();
  }

  Future<void> _loadPregnancies() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _pregnancyStorage.loadPregnancies();

      if (!mounted) return;

      setState(() {
        _pregnancies = _pregnancyStorage.pregnancies;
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

  void _updateDraft(WellnessEntry updated) {
    setState(() {
      _draft = updated;
      _isDirty = true;
    });
  }

  void _markDirty(String value) {
    if (!_isDirty) {
      setState(() {
        _isDirty = true;
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  DateTime _selectedCalendarDate() {
    final parts = _draft.calendarDate.split('-');

    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  Future<void> _selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _selectedCalendarDate();

    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: current.isBefore(DateTime(1900))
          ? current
          : DateTime(1900),
      lastDate: current.isAfter(today)
          ? current
          : today,
    );

    if (!mounted || selected == null) return;

    _updateDraft(
      _draft.copyWith(entryDate: selected),
    );
  }

  String _pregnancyLabel(PregnancyProfile pregnancy) {
    final date = pregnancy.dueDate;

    final dueDate = date == null
        ? ''
        : ' · Due ${DateFormat.yMMMd().format(date)}';

    return '${pregnancy.displayName}$dueDate'
        '${pregnancy.isHistorical ? ' · History' : ''}';
  }

  Future<void> _selectPregnancy() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Associate this entry'),
          children: [
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(context, '');
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('General wellness'),
              ),
            ),
            ..._pregnancies.map(
              (pregnancy) => SimpleDialogOption(
                onPressed: () {
                  Navigator.pop(context, pregnancy.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                  ),
                  child: Text(_pregnancyLabel(pregnancy)),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (!mounted || selected == null) return;

    _updateDraft(
      _draft.copyWith(
        pregnancyId: selected.isEmpty ? null : selected,
        clearPregnancy: selected.isEmpty,
      ),
    );
  }

  String get _selectedPregnancyLabel {
    if (_draft.pregnancyId == null) {
      return 'General wellness';
    }

    for (final pregnancy in _pregnancies) {
      if (pregnancy.id == _draft.pregnancyId) {
        return _pregnancyLabel(pregnancy);
      }
    }

    return 'Previously associated pregnancy';
  }

  bool _categoryHasContent(WellnessCategory category) {
    switch (category) {
      case WellnessCategory.emotional:
        return _draft.hasEmotionalWellness;

      case WellnessCategory.sleep:
        return _draft.sleepQuality != null ||
            _draft.energy != null ||
            _sleepHours.text.trim().isNotEmpty;

      case WellnessCategory.physical:
        return _draft.symptomsReported ||
            _draft.discomfort != null ||
            _activityMinutes.text.trim().isNotEmpty ||
            _physicalNotes.text.trim().isNotEmpty;

      case WellnessCategory.nutrition:
        return _draft.appetite != null ||
            _waterIntake.text.trim().isNotEmpty ||
            _nutritionNotes.text.trim().isNotEmpty;

      case WellnessCategory.pregnancy:
        return _pregnancyObservations.text.trim().isNotEmpty ||
            _movementNotes.text.trim().isNotEmpty;

      case WellnessCategory.journal:
        return _journal.text.trim().isNotEmpty;

      case WellnessCategory.appointments:
        return _appointmentNotes.text.trim().isNotEmpty ||
            _providerQuestions.text.trim().isNotEmpty;
    }
  }

  int get _answeredCategories {
    return WellnessCategory.values
        .where(_categoryHasContent)
        .length;
  }

  String? _validateNumber(
    String? value, {
    required double maximum,
    bool wholeNumber = false,
  }) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) return null;

    final number = double.tryParse(text);

    if (number == null ||
        !number.isFinite ||
        number < 0 ||
        number > maximum) {
      return 'Enter a number between 0 and $maximum.';
    }

    if (wholeNumber && int.tryParse(text) == null) {
      return 'Enter a whole number.';
    }

    return null;
  }

  bool _validateCurrentSection() {
    return _formKey.currentState?.validate() ?? true;
  }

  void _nextStep() {
    if (!_validateCurrentSection()) return;

    FocusScope.of(context).unfocus();

    if (_currentStep == WellnessCategory.values.length - 1) {
      _openReview();
      return;
    }

    setState(() {
      _currentStep++;
    });

    _scrollToTop();
  }

  void _previousStep() {
    if (_currentStep == 0) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _currentStep--;
    });

    _scrollToTop();
  }

  void _skipStep() {
    // Skip leaves existing answers unchanged.
    // It never silently deletes entered information.

    _nextStep();
  }

  void _openReview() {
    if (!_validateCurrentSection()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isReviewing = true;
    });

    _scrollToTop();
  }

  void _returnToCategory(WellnessCategory category) {
    setState(() {
      _currentStep = category.index;
      _isReviewing = false;
    });

    _scrollToTop();
  }

  WellnessEntry? _buildFinalEntry() {
    final sleepError = _validateNumber(
      _sleepHours.text,
      maximum: 24,
    );

    final activityError = _validateNumber(
      _activityMinutes.text,
      maximum: 1440,
      wholeNumber: true,
    );

    final waterError = _validateNumber(
      _waterIntake.text,
      maximum: double.maxFinite,
    );

    if (sleepError != null) {
      _returnToCategory(WellnessCategory.sleep);
      _showMessage('Please review your sleep hours.');
      return null;
    }

    if (activityError != null) {
      _returnToCategory(WellnessCategory.physical);
      _showMessage('Please review your activity minutes.');
      return null;
    }

    if (waterError != null) {
      _returnToCategory(WellnessCategory.nutrition);
      _showMessage('Please review your water intake.');
      return null;
    }

    final sleep = _sleepHours.text.trim();
    final activity = _activityMinutes.text.trim();
    final water = _waterIntake.text.trim();

    return _draft.copyWith(
      sleepHours: double.tryParse(sleep),
      clearSleepHours: sleep.isEmpty,

      activityMinutes: int.tryParse(activity),
      clearActivityMinutes: activity.isEmpty,

      waterIntakeMl: double.tryParse(water),
      clearWaterIntake: water.isEmpty,

      physicalNotes: _physicalNotes.text.trim(),
      nutritionNotes: _nutritionNotes.text.trim(),

      pregnancyObservations:
          _pregnancyObservations.text.trim(),

      movementNotes: _movementNotes.text.trim(),

      journalEntry: _journal.text.trim(),

      appointmentNotes: _appointmentNotes.text.trim(),

      providerQuestions: _providerQuestions.text.trim(),
    );
  }

  Future<void> _saveEntry() async {
    if (_isSaving) return;

    final entry = _buildFinalEntry();

    if (entry == null) return;

    if (!entry.hasContent) {
      _showMessage(
        'Add at least one answer before saving.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final WellnessEntry saved;

      if (_isEditing) {
        saved = await _storage.updateEntry(
          entry,
          expectedUpdatedAt:
              widget.existingEntry!.updatedAt,
        );
      } else {
        saved = await _storage.saveEntry(entry);
      }

      if (!mounted) return;

      setState(() {
        _draft = saved;
        _isDirty = false;
        _isSaving = false;
        _allowPop = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pop(context, saved);
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        'Unable to save this entry. Your answers are '
        'still here. Please try again.',
      );
    }
  }

  Future<void> _requestExit() async {
    if (_isSaving) return;

    var shouldExit = !_isDirty;

    if (_isDirty) {
      shouldExit = await showDialog<bool>(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: const Text(
                  'Discard unsaved changes?',
                ),
                content: const Text(
                  'Your unsaved answers will be lost. '
                  'Previously saved wellness entries '
                  'will not be affected.',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context, false);
                    },
                    child: const Text('Keep editing'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(context, true);
                    },
                    child: const Text('Discard'),
                  ),
                ],
              );
            },
          ) ??
          false;
    }

    if (!mounted || !shouldExit) return;

    setState(() {
      _allowPop = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  Widget _rating({
    required String title,
    required int? value,
    required List<String> labels,
    required ValueChanged<int?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: WellnessRatingInput(
        title: title,
        value: value,
        labels: labels,
        onChanged: onChanged,
        enabled: !_isSaving,
      ),
    );
  }

  Widget _notesField({
    required String label,
    required TextEditingController controller,
    String? hint,
    int lines = 4,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        minLines: lines,
        maxLines: lines + 3,
        enabled: !_isSaving,
        onChanged: _markDirty,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: true,
        ),
      ),
    );
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required double maximum,
    bool wholeNumber = false,
    String? helperText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        enabled: !_isSaving,
        keyboardType: TextInputType.numberWithOptions(
          decimal: !wholeNumber,
        ),
        onChanged: _markDirty,
        validator: (value) => _validateNumber(
          value,
          maximum: maximum,
          wholeNumber: wholeNumber,
        ),
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          helperMaxLines: 3,
        ),
      ),
    );
  }

  Widget _buildEmotionalSection() {
    return Column(
      children: [
        _rating(
          title: 'How is your mood?',
          value: _draft.mood,
          labels: const [
            'Very low',
            'Low',
            'Okay',
            'Good',
            'Very good',
          ],
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                mood: value,
                clearMood: value == null,
              ),
            );
          },
        ),
        _rating(
          title: 'How stressed do you feel?',
          value: _draft.stress,
          labels: _intensityLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                stress: value,
                clearStress: value == null,
              ),
            );
          },
        ),
        _rating(
          title: 'How anxious do you feel?',
          value: _draft.anxiety,
          labels: _intensityLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                anxiety: value,
                clearAnxiety: value == null,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSleepSection() {
    return Column(
      children: [
        _numberField(
          label: 'Hours slept',
          controller: _sleepHours,
          maximum: 24,
          helperText:
              'Enter the sleep duration you are reporting.',
        ),
        _rating(
          title: 'How was your sleep quality?',
          value: _draft.sleepQuality,
          labels: _qualityLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                sleepQuality: value,
                clearSleepQuality: value == null,
              ),
            );
          },
        ),
        _rating(
          title: 'How is your energy?',
          value: _draft.energy,
          labels: _levelLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                energy: value,
                clearEnergy: value == null,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSymptoms() {
    final options = {
      ..._symptomOptions,
      ..._draft.symptoms,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Have you experienced any symptoms?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('No symptoms'),
              selected: _draft.explicitlyReportedNoSymptoms,
              onSelected: (selected) {
                _updateDraft(
                  selected
                      ? _draft.copyWith(
                          symptoms: [],
                          symptomsReported: true,
                        )
                      : _draft.copyWith(
                          clearSymptoms: true,
                        ),
                );
              },
            ),
            ...options.map(
              (symptom) => FilterChip(
                label: Text(symptom),
                selected: _draft.symptoms.contains(symptom),
                onSelected: (selected) {
                  final symptoms = _draft.symptoms.toSet();

                  if (selected) {
                    symptoms.add(symptom);
                  } else {
                    symptoms.remove(symptom);
                  }

                  _updateDraft(
                    symptoms.isEmpty
                        ? _draft.copyWith(
                            clearSymptoms: true,
                          )
                        : _draft.copyWith(
                            symptoms: symptoms.toList(),
                            symptomsReported: true,
                          ),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                !_draft.symptomsReported
                    ? 'Not answered'
                    : _draft.explicitlyReportedNoSymptoms
                        ? 'No symptoms reported'
                        : '${_draft.symptoms.length} selected',
              ),
            ),
            if (_draft.symptomsReported)
              TextButton(
                onPressed: () {
                  _updateDraft(
                    _draft.copyWith(clearSymptoms: true),
                  );
                },
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPhysicalSection() {
    return Column(
      children: [
        _buildSymptoms(),
        _rating(
          title: 'How much discomfort are you feeling?',
          value: _draft.discomfort,
          labels: _intensityLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                discomfort: value,
                clearDiscomfort: value == null,
              ),
            );
          },
        ),
        _numberField(
          label: 'Activity minutes',
          controller: _activityMinutes,
          maximum: 1440,
          wholeNumber: true,
          helperText:
              'Enter the activity duration you are reporting.',
        ),
        _notesField(
          label: 'Physical wellness notes',
          controller: _physicalNotes,
          hint: 'Anything else you would like to record?',
        ),
      ],
    );
  }

  Widget _buildNutritionSection() {
    return Column(
      children: [
        _numberField(
          label: 'Water intake (mL)',
          controller: _waterIntake,
          maximum: double.maxFinite,
          helperText:
              'Enter the amount you are reporting.',
        ),
        _rating(
          title: 'How is your appetite?',
          value: _draft.appetite,
          labels: _levelLabels,
          onChanged: (value) {
            _updateDraft(
              _draft.copyWith(
                appetite: value,
                clearAppetite: value == null,
              ),
            );
          },
        ),
        _notesField(
          label: 'Nutrition notes',
          controller: _nutritionNotes,
          hint: 'Meals, cravings or other observations.',
        ),
      ],
    );
  }

  Widget _buildPregnancySection() {
    return Column(
      children: [
        _notesField(
          label: 'Pregnancy observations',
          controller: _pregnancyObservations,
          hint: 'Changes or experiences you want to remember.',
        ),
        _notesField(
          label: 'Movement observations',
          controller: _movementNotes,
          hint: 'Personal observations about movement.',
        ),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'These are personal observations, not an '
              'assessment of fetal health. If you notice '
              'reduced or changed fetal movement, contact '
              'your maternity care team promptly. Do not '
              'wait for SoundScope to assess it.',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJournalSection() {
    return _notesField(
      label: 'Personal journal',
      controller: _journal,
      hint: 'Write whatever is on your mind.',
      lines: 8,
    );
  }

  Widget _buildAppointmentsSection() {
    return Column(
      children: [
        _notesField(
          label: 'Appointment notes',
          controller: _appointmentNotes,
          hint: 'Information you want to remember.',
        ),
        _notesField(
          label: 'Questions for your provider',
          controller: _providerQuestions,
          hint: 'Anything you would like to discuss.',
        ),
      ],
    );
  }

  Widget _buildCategoryContent() {
    switch (_category) {
      case WellnessCategory.emotional:
        return _buildEmotionalSection();

      case WellnessCategory.sleep:
        return _buildSleepSection();

      case WellnessCategory.physical:
        return _buildPhysicalSection();

      case WellnessCategory.nutrition:
        return _buildNutritionSection();

      case WellnessCategory.pregnancy:
        return _buildPregnancySection();

      case WellnessCategory.journal:
        return _buildJournalSection();

      case WellnessCategory.appointments:
        return _buildAppointmentsSection();
    }
  }

  Widget _buildEntryInformation() {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Entry date'),
            subtitle: Text(
              DateFormat.yMMMMd().format(
                _selectedCalendarDate(),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _isSaving ? null : _selectDate,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Pregnancy association'),
            subtitle: Text(_selectedPregnancyLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: _isSaving ? null : _selectPregnancy,
          ),
        ],
      ),
    );
  }

  Widget _buildProgress() {
    final total = WellnessCategory.values.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Section ${_currentStep + 1} of $total',
              ),
            ),
            Text('$_answeredCategories answered'),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: (_currentStep + 1) / total,
          minHeight: 7,
          borderRadius: BorderRadius.circular(10),
        ),
      ],
    );
  }

  Widget _buildCategoryHeader() {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Text(
              _category.emoji,
              style: const TextStyle(fontSize: 52),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _category.title,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _category.description,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Everything is optional.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildGuidedCheckIn() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildEntryInformation(),
          const SizedBox(height: 20),
          _buildProgress(),
          _buildCategoryHeader(),
          _buildCategoryContent(),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _currentStep == 0
                    ? null
                    : _previousStep,
                child: const Text('Back'),
              ),
              TextButton(
                onPressed: _skipStep,
                child: const Text('Skip'),
              ),
              FilledButton.icon(
                onPressed: _nextStep,
                icon: const Icon(Icons.arrow_forward),
                label: Text(
                  _currentStep ==
                          WellnessCategory.values.length - 1
                      ? 'Review'
                      : 'Next',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _openReview,
            child: const Text('Finish check-in early'),
          ),
        ],
      ),
    );
  }

  Widget _buildReview() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildEntryInformation(),
        const SizedBox(height: 24),
        const ExcludeSemantics(
          child: Text(
            '💜',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 48),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Review your check-in',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'You answered $_answeredCategories of '
          '${WellnessCategory.values.length} categories.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        ...WellnessCategory.values.map(
          (category) {
            final answered = _categoryHasContent(category);

            return Card(
              child: ListTile(
                leading: Text(
                  category.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
                title: Text(category.title),
                subtitle: Text(
                  answered
                      ? 'Contains information'
                      : 'Not answered',
                ),
                trailing: Icon(
                  answered
                      ? Icons.check_circle_outline
                      : Icons.edit_outlined,
                ),
                onTap: _isSaving
                    ? null
                    : () => _returnToCategory(category),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Your wellness entries are currently stored '
              'locally on this device. App-level encryption '
              'and secure account storage are not yet '
              'implemented. Use fictional information only '
              'during prototype testing.',
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _isSaving || _answeredCategories == 0
              ? null
              : _saveEntry,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: Text(
            _isSaving
                ? 'Saving...'
                : _isEditing
                    ? 'Save changes'
                    : 'Save wellness entry',
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _isSaving
              ? null
              : () {
                  setState(() {
                    _isReviewing = false;
                  });
                  _scrollToTop();
                },
          child: const Text('Continue editing'),
        ),
      ],
    );
  }

  Widget _buildLoadingError() {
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
              'Unable to load pregnancy information.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadPregnancies,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _requestExit();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isEditing
                ? 'Edit wellness entry'
                : 'Wellness check-in',
          ),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close check-in',
            onPressed: _isSaving ? null : _requestExit,
          ),
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _hasError
                  ? _buildLoadingError()
                  : SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(20),
                      child: _isReviewing
                          ? _buildReview()
                          : _buildGuidedCheckIn(),
                    ),
        ),
      ),
    );
  }
}