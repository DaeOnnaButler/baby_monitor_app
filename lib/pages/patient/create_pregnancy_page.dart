import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/pregnancy_storage_service.dart';

class CreatePregnancyPage extends StatefulWidget {
  const CreatePregnancyPage({super.key});

  @override
  State<CreatePregnancyPage> createState() => _CreatePregnancyPageState();
}

class _CreatePregnancyPageState extends State<CreatePregnancyPage> {
  final _storage = PregnancyStorageService();

  final _nameController = TextEditingController();

  DateTime? _dueDate;
  int? _expectedBabyCount;

  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _babyCountLabel(int count) {
    switch (count) {
      case 0:
        return 'Not sure yet';
      case 1:
        return 'One baby';
      case 2:
        return 'Twins';
      case 3:
        return 'Triplets';
      case 4:
        return 'Quadruplets';
      case 5:
        return 'Quintuplets';
      default:
        return '$count babies';
    }
  }

  Future<void> _selectDueDate() async {
    final now = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 140)),
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Select estimated due date',
    );

    if (selectedDate != null && mounted) {
      setState(() {
        _dueDate = selectedDate;
      });
    }
  }

  Future<bool> _confirmArchive(
    String pregnancyName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start a new pregnancy?'),
        content: Text(
          'Your current pregnancy, "$pregnancyName", '
          'will be moved to your pregnancy history.\n\n'
          'Its pregnancy information and baby profiles '
          'will be preserved. Your existing audio '
          'recordings will not be deleted.\n\n'
          'You do not need to provide a reason for '
          'archiving your current pregnancy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _createPregnancy() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      await _storage.loadPregnancies();

      if (!mounted) return;

      final currentPregnancy = _storage.currentPregnancy;

      bool archiveCurrent = false;

      if (currentPregnancy != null) {
        archiveCurrent = await _confirmArchive(
          currentPregnancy.displayName,
        );

        if (!archiveCurrent || !mounted) return;

        if (_storage.currentPregnancyId != currentPregnancy.id) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Your current pregnancy has changed. '
                'Please review and try again.',
              ),
            ),
          );

          return;
        }
      }

      await _storage.createPregnancy(
        name: _nameController.text.trim(),
        dueDate: _dueDate,
        expectedBabyCount: _expectedBabyCount,
        archiveCurrentPregnancy: archiveCurrent,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to create your pregnancy profile. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('New Pregnancy'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 12),
              Center(
                child: CircleAvatar(
                  radius: 42,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.favorite_border,
                    size: 40,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Your pregnancy journey',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Create a pregnancy profile whenever '
                'you are ready. You can update your '
                'information later.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                'Pregnancy information',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                enabled: !_isSaving,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Pregnancy name (optional)',
                  hintText: 'My Pregnancy Journey',
                  prefixIcon: Icon(
                    Icons.favorite_border,
                  ),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 20),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _isSaving ? null : _selectDueDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Estimated due date',
                    prefixIcon: const Icon(
                      Icons.calendar_today_outlined,
                    ),
                    suffixIcon: _dueDate != null
                        ? IconButton(
                            tooltip: 'Clear due date',
                            onPressed: _isSaving
                                ? null
                                : () {
                                    setState(() {
                                      _dueDate = null;
                                    });
                                  },
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(
                            Icons.chevron_right,
                          ),
                  ),
                  child: Text(
                    _dueDate == null
                        ? 'Not selected'
                        : DateFormat(
                            'MMMM d, yyyy',
                          ).format(_dueDate!),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Use the estimated due date provided '
                'by your healthcare professional.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<int>(
                initialValue: _expectedBabyCount ?? 0,
                decoration: const InputDecoration(
                  labelText: 'Number of babies',
                  prefixIcon: Icon(
                    Icons.family_restroom,
                  ),
                ),
                items: List.generate(
                  9,
                  (index) => DropdownMenuItem<int>(
                    value: index,
                    child: Text(
                      _babyCountLabel(index),
                    ),
                  ),
                ),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _expectedBabyCount =
                              value == null || value == 0 ? null : value;
                        });
                      },
              ),
              const SizedBox(height: 12),
              Text(
                'It is okay if you do not know yet. '
                'You can update the number of babies '
                'and personalize their profiles later.',
                style: theme.textTheme.bodySmall,
              ),
              if (_expectedBabyCount != null) ...[
                const SizedBox(height: 28),
                Text(
                  'Your baby profiles',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (var index = 0; index < _expectedBabyCount!; index++)
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.favorite_border,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        'Baby ${String.fromCharCode(
                          65 + index,
                        )}',
                      ),
                      subtitle: const Text(
                        'Personalize after creating '
                        'your pregnancy',
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 24),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.history),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your previous journeys '
                          'matter too. Starting a new '
                          'pregnancy will not delete '
                          'your existing audio memories.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Development prototype: use '
                    'fictional information only. '
                    'Pregnancy information is currently '
                    'stored locally without secure '
                    'account protection.',
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _isSaving ? null : _createPregnancy,
                icon: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.check),
                label: Text(
                  _isSaving ? 'Creating pregnancy...' : 'Create Pregnancy',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
