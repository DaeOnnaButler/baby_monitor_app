import 'package:flutter/material.dart';

import '../models/pregnancy_profile.dart';
import '../services/pregnancy_storage_service.dart';

class SaveRecordingResult {
  final String name;
  final String notes;
  final bool isFavorite;
  final bool discard;
  final String? pregnancyId;
  final List<String> babyIds;

  const SaveRecordingResult({
    required this.name,
    this.notes = '',
    this.isFavorite = false,
    this.discard = false,
    this.pregnancyId,
    this.babyIds = const [],
  });
}

class SaveRecordingDialog extends StatefulWidget {
  final String? suggestedPregnancyId;
  final PregnancyStorageService? pregnancyStorageService;
  final SaveRecordingResult? initialResult;

  const SaveRecordingDialog({
    super.key,
    this.suggestedPregnancyId,
    this.pregnancyStorageService,
    this.initialResult,
  });

  @override
  State<SaveRecordingDialog> createState() => _SaveRecordingDialogState();
}

class _SaveRecordingDialogState extends State<SaveRecordingDialog> {
  late final PregnancyStorageService _pregnancyStorage;

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _notesController = TextEditingController();

  List<PregnancyProfile> _pregnancies = [];

  String? _selectedPregnancyId;

  final Set<String> _selectedBabyIds = {};

  bool _isFavorite = false;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();

    _pregnancyStorage =
        widget.pregnancyStorageService ?? PregnancyStorageService();

    final initial = widget.initialResult;

    if (initial != null) {
      _nameController.text = initial.name;
      _notesController.text = initial.notes;
      _isFavorite = initial.isFavorite;
    }

    _loadPregnancies();
  }

  Future<void> _loadPregnancies() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _pregnancyStorage.loadPregnancies();

      final pregnancies = List<PregnancyProfile>.of(
        _pregnancyStorage.pregnancies,
      );

      final initial = widget.initialResult;

      final suggestedId =
          initial != null ? initial.pregnancyId : widget.suggestedPregnancyId;

      if (!mounted) return;

      setState(() {
        _pregnancies = pregnancies;

        _selectedPregnancyId = pregnancies.any(
          (item) => item.id == suggestedId,
        )
            ? suggestedId
            : null;

        _selectedBabyIds.clear();

        final pregnancy = _selectedPregnancy;

        if (initial != null && pregnancy != null) {
          final validIds = pregnancy.babies.map((baby) => baby.id).toSet();

          _selectedBabyIds.addAll(
            initial.babyIds.where(validIds.contains),
          );
        }

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _hasError = true;
        _pregnancies = [];
        _selectedPregnancyId = null;
        _selectedBabyIds.clear();
      });
    }
  }

  PregnancyProfile? get _selectedPregnancy {
    for (final pregnancy in _pregnancies) {
      if (pregnancy.id == _selectedPregnancyId) {
        return pregnancy;
      }
    }

    return null;
  }

  String _pregnancyLabel(
    PregnancyProfile pregnancy,
  ) {
    if (pregnancy.isHistorical) {
      return '${pregnancy.displayName} (History)';
    }

    if (!pregnancy.allowsPregnancyUpdates) {
      return '${pregnancy.displayName} (Paused)';
    }

    return '${pregnancy.displayName} (Current)';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save({bool useTimestamp = false}) {
    if (_isLoading) return;

    Navigator.of(context).pop(
      SaveRecordingResult(
        name: useTimestamp ? '' : _nameController.text.trim(),
        notes: _notesController.text.trim(),
        isFavorite: _isFavorite,
        pregnancyId: _selectedPregnancyId,
        babyIds: List<String>.unmodifiable(
          _selectedBabyIds,
        ),
      ),
    );
  }

  Future<void> _confirmDiscard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Discard this recording?',
        ),
        content: const Text(
          'This recording will not be saved. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Discard recording'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop(
        const SaveRecordingResult(
          name: '',
          discard: true,
        ),
      );
    }
  }

  Widget _buildPregnancySelection(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final pregnancy = _selectedPregnancy;

    if (_isLoading) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Loading pregnancy profiles...'),
          SizedBox(height: 8),
          LinearProgressIndicator(),
        ],
      );
    }

    if (_hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pregnancy profiles could not be loaded. '
            'You can still save this recording '
            'without an association.',
          ),
          TextButton.icon(
            onPressed: _loadPregnancies,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      );
    }

    if (_pregnancies.isEmpty) {
      return Text(
        'This recording will be saved without '
        'a pregnancy association.',
        style: theme.textTheme.bodySmall,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Organize your memory',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey(_selectedPregnancyId),
          initialValue: _selectedPregnancyId ?? '',
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Pregnancy (optional)',
            prefixIcon: Icon(
              Icons.favorite_border,
            ),
          ),
          items: [
            const DropdownMenuItem<String>(
              value: '',
              child: Text('No pregnancy association'),
            ),
            ..._pregnancies.map(
              (item) => DropdownMenuItem<String>(
                value: item.id,
                child: Text(
                  _pregnancyLabel(item),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedPregnancyId =
                  value == null || value.isEmpty ? null : value;

              _selectedBabyIds.clear();
            });
          },
        ),
        if (pregnancy != null && pregnancy.babies.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Baby associations (optional)',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          const Text(
            'Select one or more baby profiles, '
            'or leave them unselected.',
          ),
          ...pregnancy.babies.map(
            (baby) => CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _selectedBabyIds.contains(
                baby.id,
              ),
              title: Text(baby.displayName),
              subtitle: baby.isArchived ? const Text('Archived profile') : null,
              onChanged: (selected) {
                setState(() {
                  if (selected == true) {
                    _selectedBabyIds.add(baby.id);
                  } else {
                    _selectedBabyIds.remove(baby.id);
                  }
                });
              },
            ),
          ),
          Text(
            'Baby labels are for organizing '
            'personal memories. They do not identify '
            'the source of recorded sounds.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (pregnancy != null && pregnancy.babies.isEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'This memory can be associated with '
            'the pregnancy without selecting '
            'an individual baby.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (pregnancy == null) ...[
          const SizedBox(height: 12),
          Text(
            'Your recording will be saved '
            'as an unassigned memory.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: Icon(
          Icons.favorite_border_rounded,
          color: colors.primary,
          size: 36,
        ),
        title: const Text(
          'Save this moment',
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Would you like to give your recording '
                'a special name?',
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Recording name (optional)',
                  hintText: 'Our little moment',
                ),
              ),
              const SizedBox(height: 12),
              _buildPregnancySelection(context),
              const SizedBox(height: 20),
              TextField(
                controller: _notesController,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Personal note (optional)',
                  hintText: 'What made this moment special?',
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isFavorite,
                activeColor: colors.primary,
                title: const Text(
                  'Mark as a special memory',
                ),
                secondary: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: colors.primary,
                ),
                onChanged: (value) {
                  setState(() {
                    _isFavorite = value ?? false;
                  });
                },
              ),
              Text(
                'If you leave the name blank, your '
                'recording will be named using its '
                'date and time.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLoading ? null : () => _save(),
                  child: const Text('Save recording'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isLoading
                      ? null
                      : () => _save(
                            useTimestamp: true,
                          ),
                  child: const Text(
                    'Save with date & time',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.error,
                  ),
                  onPressed: _confirmDiscard,
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                  label: const Text(
                    'Discard recording',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
