import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/pregnancy_profile.dart';
import '../../models/pregnancy_status.dart';
import '../../models/pregnancy_storage_state.dart';
import '../../services/pregnancy_storage_service.dart';
import '../../services/recording_storage_service.dart';
import '../../models/audio_recording.dart';
import 'saved_recordings_page.dart';

class PregnancyHistoryDetailsPage extends StatefulWidget {
  final String pregnancyId;

  const PregnancyHistoryDetailsPage({
    super.key,
    required this.pregnancyId,
  });

  @override
  State<PregnancyHistoryDetailsPage> createState() =>
      _PregnancyHistoryDetailsPageState();
}

class _PregnancyHistoryDetailsPageState
    extends State<PregnancyHistoryDetailsPage> {
  final _storage = PregnancyStorageService();

  final _recordingStorage = RecordingStorageService();

  List<AudioRecording> _pregnancyRecordings = [];

  bool _isRestoring = false;
  bool _isLoadingMemories = true;
  bool _hasMemoryError = false;
  bool _isOpeningMemories = false;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  Future<void> _loadMemories() async {
    if (!mounted) return;

    setState(() {
      _isLoadingMemories = true;
      _hasMemoryError = false;
    });

    try {
      final recordings = await _recordingStorage.getRecordingsForPregnancy(
        widget.pregnancyId,
      );

      if (!mounted) return;

      setState(() {
        _pregnancyRecordings = recordings;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _hasMemoryError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMemories = false;
        });
      }
    }
  }

  int get _favoriteCount =>
      _pregnancyRecordings.where((recording) => recording.isFavorite).length;

  List<AudioRecording> _recordingsForBaby(String babyId) {
    return _pregnancyRecordings
        .where(
          (recording) => recording.babyIds.contains(babyId),
        )
        .toList();
  }

  String _memoryCountLabel(
    int count,
    int favorites,
  ) {
    final recordingLabel = count == 1 ? 'recording' : 'recordings';

    final favoriteLabel = favorites == 1 ? 'favorite' : 'favorites';

    return '$count $recordingLabel · '
        '$favorites $favoriteLabel';
  }

  String _babyMemorySummary(String babyId) {
    if (_isLoadingMemories) {
      return 'Loading audio memories...';
    }

    if (_hasMemoryError) {
      return 'Memory count unavailable';
    }

    final recordings = _recordingsForBaby(babyId);

    final favorites =
        recordings.where((recording) => recording.isFavorite).length;

    return _memoryCountLabel(
      recordings.length,
      favorites,
    );
  }

  Future<void> _openMemories({
    String? babyId,
  }) async {
    if (_isRestoring || _isOpeningMemories) return;

    setState(() {
      _isOpeningMemories = true;
    });

    try {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SavedRecordingsPage(
            initialPregnancyId: widget.pregnancyId,
            initialBabyId: babyId,
          ),
        ),
      );

      if (!mounted) return;

      await _loadMemories();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to open your memories. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningMemories = false;
        });
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Not provided';

    return DateFormat('MMMM d, yyyy').format(date);
  }

  bool _requiresReopening(PregnancyProfile pregnancy) {
    return pregnancy.status == PregnancyStatus.completed ||
        pregnancy.endedAt != null;
  }

  Future<void> _restorePregnancy(
    PregnancyProfile pregnancy,
  ) async {
    if (_isRestoring) return;

    final currentPregnancy = _storage.currentPregnancy;
    final expectedCurrentId = currentPregnancy?.id;
    final isCompleted = _requiresReopening(pregnancy);

    final actionLabel =
        isCompleted ? 'Reopen Pregnancy' : 'Unarchive Pregnancy';

    final message = StringBuffer();

    message.write(
      'Would you like to return "${pregnancy.displayName}" '
      'to your current pregnancy?\n\n',
    );

    if (currentPregnancy != null) {
      message.write(
        'Your current pregnancy, '
        '"${currentPregnancy.displayName}", '
        'will be moved to your pregnancy history. '
        'Its information and baby profiles will be preserved.\n\n',
      );
    }

    if (isCompleted) {
      message.write(
        'This pregnancy was previously completed. '
        'Reopening it will change its status and clear '
        'any previously recorded end date.\n\n',
      );
    }

    message.write(
      'Your pregnancy information, baby profiles, '
      'and existing audio recordings will not be deleted.\n\n'
      'Pregnancy updates will remain paused until '
      'you choose to resume them. Your existing display '
      'preferences will remain unchanged.',
    );

    setState(() => _isRestoring = true);

    var restoredSuccessfully = false;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('$actionLabel?'),
          content: SingleChildScrollView(
            child: Text(message.toString()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                false,
              ),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialogContext,
                true,
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      );

      if (confirmed != true || !mounted) return;

      await _storage.restorePregnancy(
        pregnancy.id,
        archiveCurrentPregnancy: currentPregnancy != null,
        expectedCurrentPregnancyId: expectedCurrentId,
        reopenCompletedPregnancy: isCompleted,
      );

      restoredSuccessfully = true;
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to restore this pregnancy. '
            'Please review your pregnancy information '
            'and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }

    if (restoredSuccessfully && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
  ) {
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

  Widget _informationTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(value),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    PregnancyProfile pregnancy,
  ) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: theme.colorScheme.surface,
              child: Icon(
                Icons.favorite_border,
                size: 36,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              pregnancy.displayName,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Chip(
              avatar: const Icon(
                Icons.history,
                size: 18,
              ),
              label: Text(pregnancy.status.label),
            ),
            const SizedBox(height: 12),
            const Text(
              'A part of your personal journey, '
              'preserved for whenever you wish '
              'to revisit it.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestorationControls(
    BuildContext context,
    PregnancyProfile pregnancy,
  ) {
    final isCompleted = _requiresReopening(pregnancy);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, 'Manage This Pregnancy'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isCompleted
                      ? 'Reopen this pregnancy'
                      : 'Restore this pregnancy',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  isCompleted
                      ? 'If you completed this pregnancy '
                          'by mistake or need to return it '
                          'to your current pregnancies, '
                          'you can reopen it here.'
                      : 'If you archived this pregnancy '
                          'by mistake or would like to '
                          'return to it, you can unarchive '
                          'it whenever you are ready.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your pregnancy information and baby '
                  'profiles will be preserved. Pregnancy '
                  'updates will remain paused until '
                  'you choose to resume them.',
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed:
                      _isRestoring ? null : () => _restorePregnancy(pregnancy),
                  icon: Icon(
                    isCompleted ? Icons.restore : Icons.unarchive_outlined,
                  ),
                  label: Text(
                    isCompleted ? 'Reopen Pregnancy' : 'Unarchive Pregnancy',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPregnancyInformation(
    BuildContext context,
    PregnancyProfile pregnancy,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          context,
          'Pregnancy Information',
        ),
        Card(
          child: Column(
            children: [
              _informationTile(
                icon: Icons.calendar_today_outlined,
                title: 'Estimated due date',
                value: _formatDate(pregnancy.dueDate),
              ),
              const Divider(height: 1),
              _informationTile(
                icon: Icons.family_restroom,
                title: 'Expected number of babies',
                value: pregnancy.pluralityLabel,
              ),
              const Divider(height: 1),
              _informationTile(
                icon: Icons.history,
                title: 'Pregnancy status',
                value: pregnancy.status.label,
              ),
              if (pregnancy.endedAt != null) ...[
                const Divider(height: 1),
                _informationTile(
                  icon: Icons.event_available_outlined,
                  title: 'Recorded end date',
                  value: _formatDate(pregnancy.endedAt),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBabyProfiles(
    BuildContext context,
    PregnancyProfile pregnancy,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, 'Baby Profiles'),
        if (pregnancy.babies.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No individual baby profiles were '
                'saved for this pregnancy.',
              ),
            ),
          ),
        for (final baby in pregnancy.babies)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 26,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.favorite_border,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: Text(baby.displayName),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      baby.hasNickname ? baby.label : 'No nickname added',
                    ),
                    if (baby.isArchived) const Text('Archived profile'),
                    const SizedBox(height: 6),
                    Text(
                      _babyMemorySummary(baby.id),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _isRestoring || _isOpeningMemories
                          ? null
                          : () => _openMemories(
                                babyId: baby.id,
                              ),
                      icon: const Icon(
                        Icons.graphic_eq,
                        size: 18,
                      ),
                      label: const Text('View audio memories'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMemories(
    BuildContext context,
  ) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, 'Memories'),
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.graphic_eq,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Audio memories',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isLoadingMemories)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        child: LinearProgressIndicator(),
                      )
                    else if (_hasMemoryError) ...[
                      const Text(
                        'Unable to load the memory count.',
                      ),
                      TextButton.icon(
                        onPressed: _isOpeningMemories ? null : _loadMemories,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildMemoryCount(
                              context,
                              icon: Icons.audio_file_outlined,
                              count: _pregnancyRecordings.length,
                              label: 'Recordings',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMemoryCount(
                              context,
                              icon: Icons.favorite_border,
                              count: _favoriteCount,
                              label: 'Favorites',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_pregnancyRecordings.isEmpty)
                        const Text(
                          'There are no audio memories '
                          'associated with this pregnancy yet.',
                        )
                      else
                        const Text(
                          'Revisit the audio memories '
                          'you saved for this journey.',
                        ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isRestoring || _isOpeningMemories
                          ? null
                          : () => _openMemories(),
                      icon: const Icon(
                        Icons.folder_open_outlined,
                      ),
                      label: const Text(
                        'View audio memories',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You can access these recordings '
                      'without restoring this pregnancy.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(
                  Icons.auto_stories_outlined,
                ),
                title: Text('Journal entries'),
                subtitle: Text(
                  'Planned for a future update',
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(
                  Icons.collections_outlined,
                ),
                title: Text('Weekly keepsakes'),
                subtitle: Text(
                  'Planned for a future update',
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Archiving or restoring a pregnancy does '
            'not delete your audio memories. You can '
            'manage recording associations in My Memories.',
          ),
        ),
      ],
    );
  }

  Widget _buildMemoryCount(
    BuildContext context, {
    required IconData icon,
    required int count,
    required String label,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    PregnancyProfile pregnancy,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildHeader(context, pregnancy),
        _buildPregnancyInformation(
          context,
          pregnancy,
        ),
        _buildBabyProfiles(
          context,
          pregnancy,
        ),
        _buildMemories(context),
        _buildRestorationControls(
          context,
          pregnancy,
        ),
        const SizedBox(height: 24),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.favorite_border),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Every journey is personal. '
                    'You can revisit this information '
                    'whenever you feel comfortable. '
                    'There is no expectation to '
                    'document every experience.',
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
              'Development prototype: this information '
              'is stored locally. Secure accounts and '
              'research data protection are not '
              'implemented yet. Use fictional '
              'information only.',
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRestoring && !_isOpeningMemories,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pregnancy History'),
        ),
        body: SafeArea(
          child: ValueListenableBuilder<PregnancyStorageState>(
            valueListenable: _storage.stateNotifier,
            builder: (context, state, child) {
              if (_isRestoring) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Preparing your pregnancy...'),
                    ],
                  ),
                );
              }

              if (!state.isLoaded) {
                return const Center(
                  child: Text(
                    'Pregnancy information is unavailable.',
                  ),
                );
              }

              final pregnancy = state.getPregnancyById(
                widget.pregnancyId,
              );

              if (pregnancy == null || !pregnancy.isHistorical) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'This historical pregnancy '
                      'could not be found.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return _buildContent(
                context,
                pregnancy,
              );
            },
          ),
        ),
      ),
    );
  }
}
