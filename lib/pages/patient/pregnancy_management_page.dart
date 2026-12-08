import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/pregnancy_profile.dart';
import '../../models/pregnancy_status.dart';
import '../../models/pregnancy_storage_state.dart';
import '../../services/pregnancy_storage_service.dart';

import 'create_pregnancy_page.dart';
import 'pregnancy_history_details_page.dart';

class PregnancyManagementPage extends StatefulWidget {
  const PregnancyManagementPage({super.key});

  @override
  State<PregnancyManagementPage> createState() =>
      _PregnancyManagementPageState();
}

class _PregnancyManagementPageState extends State<PregnancyManagementPage> {
  final _storage = PregnancyStorageService();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadPregnancies();
  }

  Future<void> _loadPregnancies({
    bool forceReload = false,
  }) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _storage.loadPregnancies(
        forceReload: forceReload,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _performUpdate(
    Future<void> Function() operation,
  ) async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      await operation();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save your changes. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<String?> _requestText({
    required String title,
    required String label,
    required String initialValue,
  }) async {
    var value = initialValue;

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initialValue,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: label,
          ),
          onChanged: (text) => value = text,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              value.trim(),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editPregnancyName(
    PregnancyProfile pregnancy,
  ) async {
    final name = await _requestText(
      title: 'Pregnancy name',
      label: 'Optional name',
      initialValue: pregnancy.name,
    );

    if (name == null || !mounted) return;

    await _performUpdate(() async {
      await _storage.updatePregnancy(
        pregnancy.id,
        name: name,
      );
    });
  }

  Future<void> _editBabyNickname(
    PregnancyProfile pregnancy,
    String babyId,
    String currentNickname,
  ) async {
    final nickname = await _requestText(
      title: 'Edit baby nickname',
      label: 'Optional nickname',
      initialValue: currentNickname,
    );

    if (nickname == null || !mounted) return;

    await _performUpdate(() async {
      await _storage.updateBaby(
        pregnancyId: pregnancy.id,
        babyId: babyId,
        nickname: nickname,
      );
    });
  }

  Future<void> _editDueDate(
    PregnancyProfile pregnancy,
  ) async {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 10);
    final lastDate = DateTime(now.year + 2, 12, 31);

    final existing = pregnancy.dueDate;

    final initialDate = existing != null &&
            !existing.isBefore(firstDate) &&
            !existing.isAfter(lastDate)
        ? existing
        : now.add(const Duration(days: 140));

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Select estimated due date',
    );

    if (selectedDate == null || !mounted) return;

    await _performUpdate(() async {
      await _storage.updatePregnancy(
        pregnancy.id,
        dueDate: selectedDate,
      );
    });
  }

  Future<void> _clearDueDate(
    PregnancyProfile pregnancy,
  ) async {
    await _performUpdate(() async {
      await _storage.updatePregnancy(
        pregnancy.id,
        clearDueDate: true,
      );
    });
  }

  String _babyCountLabel(int? count) {
    switch (count) {
      case null:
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

  Future<void> _selectBabyCount(
    PregnancyProfile pregnancy,
  ) async {
    final minimum = pregnancy.activeBabyCount;
    final maximum = minimum > 8 ? minimum + 1 : 8;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Number of babies'),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(dialogContext);

              _performUpdate(() async {
                await _storage.updateExpectedBabyCount(
                  pregnancy.id,
                  null,
                );
              });
            },
            child: const Text('Not sure yet'),
          ),
          for (var count = 1; count <= maximum; count++)
            SimpleDialogOption(
              onPressed: count < minimum
                  ? null
                  : () {
                      Navigator.pop(dialogContext);

                      if (count == pregnancy.expectedBabyCount) {
                        return;
                      }

                      _performUpdate(() async {
                        await _storage.updateExpectedBabyCount(
                          pregnancy.id,
                          count,
                        );
                      });
                    },
              child: Text(
                _babyCountLabel(count),
                style: count < minimum
                    ? TextStyle(
                        color: Theme.of(dialogContext).disabledColor,
                      )
                    : null,
              ),
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Existing baby profiles will not be '
              'automatically removed when you change '
              'the expected number of babies.',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addAnotherBaby(
    PregnancyProfile pregnancy,
  ) async {
    final expected = pregnancy.expectedBabyCount ?? 0;
    final active = pregnancy.activeBabyCount;

    final newCount = (expected > active ? expected : active) + 1;

    await _performUpdate(() async {
      await _storage.updateExpectedBabyCount(
        pregnancy.id,
        newCount,
      );
    });
  }

  Future<bool> _confirmLifecycleAction({
    required String title,
    required String message,
    required String actionLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Future<void> _pausePregnancy(
    PregnancyProfile pregnancy,
  ) async {
    final confirmed = await _confirmLifecycleAction(
      title: 'Pause pregnancy updates?',
      message: 'You can take a break from pregnancy updates '
          'whenever you need to.\n\n'
          'Your pregnancy information, baby profiles, '
          'and existing audio memories will be preserved. '
          'You can resume updates whenever you are ready.\n\n'
          'This does not change research participation '
          'or monitoring permissions.',
      actionLabel: 'Pause updates',
    );

    if (!confirmed || !mounted) return;

    await _performUpdate(() async {
      await _storage.pausePregnancy(pregnancy.id);
    });
  }

  Future<void> _resumePregnancy(
    PregnancyProfile pregnancy,
  ) async {
    final confirmed = await _confirmLifecycleAction(
      title: 'Resume pregnancy updates?',
      message: 'Your pregnancy will return to active status. '
          'Your existing pregnancy display preferences '
          'will remain unchanged.',
      actionLabel: 'Resume updates',
    );

    if (!confirmed || !mounted) return;

    await _performUpdate(() async {
      await _storage.resumePregnancy(pregnancy.id);
    });
  }

  Future<void> _completePregnancy(
    PregnancyProfile pregnancy,
  ) async {
    final confirmed = await _confirmLifecycleAction(
      title: 'Complete this pregnancy?',
      message: 'Your pregnancy will be moved to your '
          'pregnancy history.\n\n'
          'Your pregnancy information, baby profiles, '
          'and existing audio memories will be preserved.\n\n'
          'You do not need to provide a reason, '
          'outcome, or completion date.',
      actionLabel: 'Complete pregnancy',
    );

    if (!confirmed || !mounted) return;

    await _performUpdate(() async {
      await _storage.completePregnancy(pregnancy.id);
    });
  }

  Future<void> _archivePregnancy(
    PregnancyProfile pregnancy,
  ) async {
    final confirmed = await _confirmLifecycleAction(
      title: 'Archive this pregnancy?',
      message: 'Your pregnancy will be moved to your '
          'pregnancy history and will no longer be '
          'your current pregnancy.\n\n'
          'Your pregnancy information, baby profiles, '
          'and existing audio memories will be preserved.\n\n'
          'You do not need to explain why you are '
          'archiving this pregnancy.',
      actionLabel: 'Archive pregnancy',
    );

    if (!confirmed || !mounted) return;

    await _performUpdate(() async {
      await _storage.archivePregnancy(pregnancy.id);
    });
  }

  Future<void> _openCreatePregnancy() async {
    if (_isSaving || _isLoading) return;

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const CreatePregnancyPage(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your pregnancy profile has been created.',
          ),
        ),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not provided';

    return DateFormat('MMMM d, yyyy').format(date);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }

  Widget _buildCurrentPregnancy(
    PregnancyProfile pregnancy,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current pregnancy'),
                const SizedBox(height: 8),
                Text(
                  pregnancy.displayName,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  pregnancy.status.label,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => _editPregnancyName(
                            pregnancy,
                          ),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit pregnancy name'),
                ),
              ],
            ),
          ),
        ),
        if (pregnancy.status == PregnancyStatus.paused)
          const Card(
            child: ListTile(
              leading: Icon(Icons.pause_circle_outline),
              title: Text('Pregnancy updates are paused'),
              subtitle: Text(
                'Your pregnancy information is preserved.',
              ),
            ),
          ),
        _buildSectionTitle('Pregnancy information'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.calendar_today_outlined,
                ),
                title: const Text('Estimated due date'),
                subtitle: Text(
                  _formatDate(pregnancy.dueDate),
                ),
                trailing: pregnancy.dueDate != null
                    ? IconButton(
                        tooltip: 'Clear due date',
                        onPressed: _isSaving
                            ? null
                            : () => _clearDueDate(
                                  pregnancy,
                                ),
                        icon: const Icon(Icons.close),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _isSaving ? null : () => _editDueDate(pregnancy),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.family_restroom,
                ),
                title: const Text('Number of babies'),
                subtitle: Text(
                  _babyCountLabel(
                    pregnancy.expectedBabyCount,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                ),
                onTap: _isSaving ? null : () => _selectBabyCount(pregnancy),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Use the estimated due date provided by '
            'your healthcare professional.',
          ),
        ),
        _buildSectionTitle('My Babies'),
        if (pregnancy.activeBabies.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No baby profiles have been added yet. '
                'You can add them whenever you are ready.',
              ),
            ),
          ),
        for (final baby in pregnancy.activeBabies)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.favorite_border,
                  color: theme.colorScheme.primary,
                ),
              ),
              title: Text(baby.displayName),
              subtitle: Text(
                baby.hasNickname ? baby.label : 'No nickname added',
              ),
              trailing: IconButton(
                tooltip: 'Edit ${baby.label}',
                onPressed: _isSaving
                    ? null
                    : () => _editBabyNickname(
                          pregnancy,
                          baby.id,
                          baby.nickname,
                        ),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : () => _addAnotherBaby(pregnancy),
          icon: const Icon(Icons.add),
          label: const Text('Add another baby'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Baby profiles are personal organizational '
          'labels. They do not identify individual '
          'babies in audio recordings or measure '
          'their health or development.',
        ),
      ],
    );
  }

  Widget _buildLifecycleControls(
    PregnancyProfile pregnancy,
  ) {
    final isPaused = pregnancy.status == PregnancyStatus.paused;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle('Manage Your Journey'),
        Card(
          child: Column(
            children: [
              ListTile(
                enabled: !_isSaving,
                leading: Icon(
                  isPaused
                      ? Icons.play_circle_outline
                      : Icons.pause_circle_outline,
                ),
                title: Text(
                  isPaused
                      ? 'Resume pregnancy updates'
                      : 'Pause pregnancy updates',
                ),
                subtitle: Text(
                  isPaused
                      ? 'Return to your pregnancy journey'
                      : 'Take a break whenever you need to',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _isSaving
                    ? null
                    : () {
                        if (isPaused) {
                          _resumePregnancy(pregnancy);
                        } else {
                          _pausePregnancy(pregnancy);
                        }
                      },
              ),
              const Divider(height: 1),
              ListTile(
                enabled: !_isSaving,
                leading: const Icon(
                  Icons.check_circle_outline,
                ),
                title: const Text('Complete pregnancy'),
                subtitle: const Text(
                  'Move this journey to your history',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _isSaving ? null : () => _completePregnancy(pregnancy),
              ),
              const Divider(height: 1),
              ListTile(
                enabled: !_isSaving,
                leading: const Icon(Icons.archive_outlined),
                title: const Text('Archive pregnancy'),
                subtitle: const Text(
                  'Preserve this journey without '
                  'keeping it active',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _isSaving ? null : () => _archivePregnancy(pregnancy),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.favorite_border,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Every pregnancy journey is different. '
                    'You are in control of when and how '
                    'you use these features. You do not '
                    'need to share more information '
                    'than you are comfortable with.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openPregnancyHistoryDetails(
    PregnancyProfile pregnancy,
  ) async {
    if (_isSaving || _isLoading) return;

    final restored = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => PregnancyHistoryDetailsPage(
          pregnancyId: pregnancy.id,
        ),
      ),
    );

    if (!mounted) return;

    if (restored == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your pregnancy has been restored. '
            'You can resume pregnancy updates '
            'whenever you are ready.',
          ),
        ),
      );
    }
  }

  Widget _buildHistory(
    PregnancyStorageState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSectionTitle('Pregnancy History'),
        if (!state.hasPregnancyHistory)
          const Card(
            child: ListTile(
              leading: Icon(Icons.history),
              title: Text('No previous pregnancies'),
              subtitle: Text(
                'Previous pregnancy profiles will '
                'appear here when archived or completed.',
              ),
            ),
          ),
        for (final pregnancy in state.historicalPregnancies)
          Card(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: Text(pregnancy.displayName),
              subtitle: Text(
                '${pregnancy.status.label}\n'
                '${_formatDate(pregnancy.dueDate)}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: _isSaving
                  ? null
                  : () => _openPregnancyHistoryDetails(
                        pregnancy,
                      ),
            ),
          ),
      ],
    );
  }

  Widget _buildContent(
    PregnancyStorageState state,
  ) {
    final pregnancy = state.currentPregnancy;

    return RefreshIndicator(
      onRefresh: () => _loadPregnancies(
        forceReload: true,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          if (_isSaving) const LinearProgressIndicator(),
          if (pregnancy != null) ...[
            _buildCurrentPregnancy(pregnancy),
            _buildLifecycleControls(pregnancy),
          ] else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'There is no current pregnancy in '
                  'the new pregnancy storage system.',
                ),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _isSaving || _isLoading ? null : _openCreatePregnancy,
            icon: const Icon(Icons.add),
            label: Text(
              pregnancy == null
                  ? 'Create a Pregnancy'
                  : 'Start a New Pregnancy',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pregnancy == null
                ? 'Create a pregnancy profile whenever you are ready.'
                : 'Starting a new pregnancy preserves your previous '
                    'pregnancy information and existing audio memories.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          _buildHistory(state),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Development prototype: use fictional '
                'information only. Pregnancy information '
                'is stored locally. Secure accounts and '
                'research data protection are not '
                'implemented yet.',
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage Pregnancy'),
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _hasError
                  ? Center(
                      child: FilledButton(
                        onPressed: () => _loadPregnancies(
                          forceReload: true,
                        ),
                        child: const Text(
                          'Unable to load. Try again.',
                        ),
                      ),
                    )
                  : ValueListenableBuilder<PregnancyStorageState>(
                      valueListenable: _storage.stateNotifier,
                      builder: (context, state, child) {
                        return _buildContent(state);
                      },
                    ),
        ),
      ),
    );
  }
}
