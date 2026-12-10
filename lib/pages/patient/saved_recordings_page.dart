import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/audio_recording.dart';
import '../../models/pregnancy_profile.dart';
import '../../services/pregnancy_storage_service.dart';
import '../../services/recording_storage_service.dart';
import '../../widgets/audio/saved_audio_analysis.dart';

class SavedRecordingsPage extends StatefulWidget {
  final String? initialPregnancyId;
  final String? initialBabyId;

  const SavedRecordingsPage({
    super.key,
    this.initialPregnancyId,
    this.initialBabyId,
  });

  @override
  State<SavedRecordingsPage> createState() => _SavedRecordingsPageState();
}

class _SavedRecordingsPageState extends State<SavedRecordingsPage> {
  // --------------------------------------------------
  // Services and controllers
  // --------------------------------------------------

  final RecordingStorageService _storageService = RecordingStorageService();

  final PregnancyStorageService _pregnancyStorage = PregnancyStorageService();

  final AudioPlayer _player = AudioPlayer();

  final TextEditingController _searchController = TextEditingController();

  StreamSubscription<PlayerState>? _playerSubscription;

  // --------------------------------------------------
  // Page state
  // --------------------------------------------------

  List<AudioRecording> _recordings = [];
  List<PregnancyProfile> _pregnancies = [];

  static const String _allPregnancies = '__all__';
  static const String _unassignedPregnancy = '__unassigned__';

  String _pregnancyFilter = _allPregnancies;
  String? _babyFilter;

  bool _pregnancyLoadFailed = false;

  bool _isLoading = true;
  bool _isBusy = false;
  bool _favoritesOnly = false;

  String _searchQuery = '';
  String? _playingId;
  String? _expandedAnalysisId;
  String? _errorMessage;

  // --------------------------------------------------
  // Initialization
  // --------------------------------------------------

  @override
  void initState() {
    super.initState();

    _pregnancyFilter = widget.initialPregnancyId ?? _allPregnancies;

    _babyFilter =
        widget.initialPregnancyId == null ? null : widget.initialBabyId;

    _loadRecordings();

    _playerSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;

      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _playingId = null;
        });
      }
    });
  }

  // --------------------------------------------------
  // Retrieve saved recordings
  // --------------------------------------------------

  Future<void> _loadRecordings() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final recordings = await _storageService.getRecordings();

      List<PregnancyProfile> pregnancies = [];
      bool pregnancyLoadFailed = false;

      try {
        await _pregnancyStorage.loadPregnancies();

        pregnancies = List<PregnancyProfile>.of(
          _pregnancyStorage.pregnancies,
        );
      } catch (_) {
        pregnancyLoadFailed = true;
      }

      if (!mounted) return;

      setState(() {
        _recordings = recordings;
        _pregnancies = pregnancies;
        _pregnancyLoadFailed = pregnancyLoadFailed;

        if (_pregnancyFilter != _allPregnancies &&
            _pregnancyFilter != _unassignedPregnancy &&
            !_pregnancies.any(
              (item) => item.id == _pregnancyFilter,
            )) {
          _pregnancyFilter = _allPregnancies;
          _babyFilter = null;
        }

        final selected = _findPregnancy(_pregnancyFilter);

        if (_babyFilter != null &&
            (selected == null ||
                !selected.babies.any(
                  (baby) => baby.id == _babyFilter,
                ))) {
          _babyFilter = null;
        }
      });
    } catch (e) {
      debugPrint(
        'Loading recordings failed: ${e.runtimeType}',
      );

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Unable to load your recordings. '
            'Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Search and filter
  // --------------------------------------------------

  List<AudioRecording> get _filteredRecordings {
    final query = _searchQuery.trim().toLowerCase();

    return _recordings.where((recording) {
      final matchesFavorite = !_favoritesOnly || recording.isFavorite;

      final searchableText = [
        recording.name,
        recording.notes,
        _formatDate(recording.createdAt),
        _recordingPregnancyLabel(recording),
        ..._recordingBabyLabels(recording),
      ].join(' ').toLowerCase();

      final matchesSearch = query.isEmpty || searchableText.contains(query);

      final matchesPregnancy = _pregnancyFilter == _allPregnancies ||
          (_pregnancyFilter == _unassignedPregnancy
              ? recording.pregnancyId == null
              : recording.pregnancyId == _pregnancyFilter);

      final matchesBaby =
          _babyFilter == null || recording.babyIds.contains(_babyFilter);

      return matchesFavorite &&
          matchesSearch &&
          matchesPregnancy &&
          matchesBaby;
    }).toList();
  }

  int get _favoriteCount => _recordings.where((r) => r.isFavorite).length;

  PregnancyProfile? _findPregnancy(String? id) {
    for (final pregnancy in _pregnancies) {
      if (pregnancy.id == id) {
        return pregnancy;
      }
    }

    return null;
  }

  String _pregnancyLabel(PregnancyProfile pregnancy) {
    if (pregnancy.isHistorical) {
      return '${pregnancy.displayName} (History)';
    }

    if (!pregnancy.allowsPregnancyUpdates) {
      return '${pregnancy.displayName} (Paused)';
    }

    return '${pregnancy.displayName} (Current)';
  }

  String _recordingPregnancyLabel(
    AudioRecording recording,
  ) {
    if (recording.pregnancyId == null) {
      return 'Unassigned memory';
    }

    final pregnancy = _findPregnancy(
      recording.pregnancyId,
    );

    if (pregnancy == null) {
      return 'Pregnancy profile unavailable';
    }

    return _pregnancyLabel(pregnancy);
  }

  List<String> _recordingBabyLabels(
    AudioRecording recording,
  ) {
    final pregnancy = _findPregnancy(
      recording.pregnancyId,
    );

    if (pregnancy == null) {
      return [];
    }

    return pregnancy.babies
        .where(
          (baby) => recording.babyIds.contains(baby.id),
        )
        .map(
          (baby) => baby.isArchived
              ? '${baby.displayName} (Archived)'
              : baby.displayName,
        )
        .toList();
  }

  Future<void> _changeFilters({
    required String pregnancyId,
    String? babyId,
  }) async {
    if (_isBusy || _isLoading) return;

    if (_playingId != null) {
      await _stopPlayback();

      if (!mounted || _playingId != null) return;
    }

    if (!mounted) return;

    setState(() {
      _pregnancyFilter = pregnancyId;
      _babyFilter = babyId;
    });
  }

  Widget _buildPregnancyFilters(
    BuildContext context,
  ) {
    final theme = Theme.of(context);

    final selectedPregnancy = _findPregnancy(_pregnancyFilter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Memory collections',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (_pregnancyLoadFailed) ...[
          const Text(
            'Pregnancy profiles are temporarily unavailable. '
            'Your recordings remain accessible.',
          ),
          const SizedBox(height: 12),
        ],
        DropdownButtonFormField<String>(
          key: ValueKey(_pregnancyFilter),
          initialValue: _pregnancyFilter,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Pregnancy collection',
            prefixIcon: Icon(Icons.folder_outlined),
          ),
          items: [
            const DropdownMenuItem<String>(
              value: _allPregnancies,
              child: Text('All pregnancies and memories'),
            ),
            ..._pregnancies.map(
              (pregnancy) => DropdownMenuItem<String>(
                value: pregnancy.id,
                child: Text(
                  _pregnancyLabel(pregnancy),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const DropdownMenuItem<String>(
              value: _unassignedPregnancy,
              child: Text('Unassigned memories'),
            ),
          ],
          onChanged: _isBusy || _isLoading
              ? null
              : (value) {
                  if (value == null) return;

                  _changeFilters(
                    pregnancyId: value,
                  );
                },
        ),
        if (selectedPregnancy != null &&
            selectedPregnancy.babies.isNotEmpty) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            key: ValueKey(
              '${selectedPregnancy.id}:$_babyFilter',
            ),
            initialValue: _babyFilter ?? '',
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Baby profile',
              prefixIcon: Icon(Icons.child_care),
            ),
            items: [
              const DropdownMenuItem<String>(
                value: '',
                child: Text('All baby profiles'),
              ),
              ...selectedPregnancy.babies.map(
                (baby) => DropdownMenuItem<String>(
                  value: baby.id,
                  child: Text(
                    baby.isArchived
                        ? '${baby.displayName} (Archived)'
                        : baby.displayName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _isBusy || _isLoading
                ? null
                : (value) {
                    _changeFilters(
                      pregnancyId: _pregnancyFilter,
                      babyId: value == null || value.isEmpty ? null : value,
                    );
                  },
          ),
        ],
        const SizedBox(height: 12),
        Text(
          '${_filteredRecordings.length} of '
          '${_recordings.length} recordings',
          style: theme.textTheme.bodySmall,
        ),
        if (_pregnancyFilter != _allPregnancies ||
            _babyFilter != null ||
            _favoritesOnly ||
            _searchQuery.isNotEmpty)
          TextButton.icon(
            onPressed: _isBusy || _isLoading
                ? null
                : () {
                    _searchController.clear();

                    setState(() {
                      _pregnancyFilter = _allPregnancies;
                      _babyFilter = null;
                      _favoritesOnly = false;
                      _searchQuery = '';
                    });
                  },
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Clear all filters'),
          ),
      ],
    );
  }

  Widget _buildRecordingAssociations(
    AudioRecording recording,
  ) {
    final babyLabels = _recordingBabyLabels(recording);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        Chip(
          avatar: Icon(
            recording.pregnancyId == null
                ? Icons.folder_outlined
                : Icons.favorite_border,
            size: 16,
          ),
          label: Text(
            _recordingPregnancyLabel(recording),
          ),
        ),
        ...babyLabels.map(
          (label) => Chip(
            avatar: const Icon(
              Icons.child_care,
              size: 16,
            ),
            label: Text(label),
          ),
        ),
      ],
    );
  }

  Future<void> _manageAssociations(
    AudioRecording recording,
  ) async {
    if (_isBusy || _isLoading) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await _pregnancyStorage.loadPregnancies();

      final pregnancies = List<PregnancyProfile>.of(
        _pregnancyStorage.pregnancies,
      );

      if (!mounted) return;

      final result = await showDialog<_MemoryAssociationResult>(
        context: context,
        builder: (context) => _MemoryAssociationDialog(
          recording: recording,
          pregnancies: pregnancies,
        ),
      );

      if (!mounted || result == null) return;

      if (result.pregnancyId == null) {
        await _storageService.unassignRecording(
          recording.id,
        );
      } else {
        await _storageService.assignRecording(
          recordingId: recording.id,
          pregnancyId: result.pregnancyId!,
          babyIds: result.babyIds,
        );
      }

      await _loadRecordings();

      _showMessage(
        result.pregnancyId == null
            ? 'Memory moved to unassigned memories.'
            : 'Memory associations updated.',
      );
    } catch (_) {
      _showMessage(
        'Unable to update memory associations. '
        'Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Formatting
  // --------------------------------------------------

  String _formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy · h:mm a').format(date.toLocal());
  }

  String _defaultName(DateTime date) {
    return DateFormat('MMMM d, yyyy – h:mm a').format(date.toLocal());
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;

    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }

    return '$minutes:$seconds';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // --------------------------------------------------
  // Audio playback
  // --------------------------------------------------

  Future<void> _playRecording(
    AudioRecording recording,
  ) async {
    if (_isBusy || _isLoading) return;

    if (_playingId == recording.id) {
      await _stopPlayback();
      return;
    }

    setState(() {
      _isBusy = true;
      _playingId = null;
    });

    try {
      await _player.stop();

      final path = await _storageService.getRecordingPath(
        recording,
      );

      final file = File(path);

      if (!await file.exists() || await file.length() == 0) {
        _showMessage(
          'This recording is missing or empty.',
        );

        return;
      }

      await _player.setFilePath(path);

      await _player.seek(Duration.zero);

      if (!mounted) return;

      setState(() {
        _playingId = recording.id;
        _isBusy = false;
      });

      // Handle playback errors separately so other
      // controls remain available during playback.

      unawaited(_runPlayback(recording.id));
    } catch (e) {
      debugPrint(
        'Opening recording failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to open this recording.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _runPlayback(String recordingId) async {
    try {
      await _player.play();
    } catch (e) {
      if (!mounted || _playingId != recordingId) {
        return;
      }

      setState(() {
        _playingId = null;
      });

      debugPrint(
        'Playback failed: ${e.runtimeType}',
      );

      _showMessage(
        'Unable to play this recording.',
      );
    }
  }

  Future<void> _stopPlayback() async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await _player.stop();

      if (!mounted) return;

      setState(() {
        _playingId = null;
      });
    } catch (e) {
      _showMessage(
        'Unable to stop playback.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Favorites
  // --------------------------------------------------

  Future<void> _toggleFavorite(
    AudioRecording recording,
  ) async {
    if (_isBusy || _isLoading) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final updated = recording.copyWith(
        isFavorite: !recording.isFavorite,
      );

      await _storageService.updateRecording(updated);

      await _loadRecordings();

      _showMessage(
        updated.isFavorite
            ? 'Added to your special memories.'
            : 'Removed from your special memories.',
      );
    } catch (e) {
      _showMessage(
        'Unable to update this memory.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Rename recording and edit notes
  // --------------------------------------------------

  Future<void> _editRecording(
    AudioRecording recording,
  ) async {
    if (_isBusy || _isLoading) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final updated = await showDialog<AudioRecording>(
        context: context,
        builder: (context) => _EditMemoryDialog(
          recording: recording,
          defaultName: _defaultName(recording.createdAt),
        ),
      );

      if (!mounted || updated == null) return;

      await _storageService.updateRecording(updated);

      await _loadRecordings();

      _showMessage('Memory updated.');
    } catch (e) {
      _showMessage(
        'Unable to save your changes.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Delete recording
  // --------------------------------------------------

  Future<void> _deleteRecording(
    AudioRecording recording,
  ) async {
    if (_isBusy || _isLoading) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final colors = Theme.of(dialogContext).colorScheme;

          return AlertDialog(
            icon: Icon(
              Icons.delete_outline,
              color: colors.error,
              size: 36,
            ),
            title: const Text(
              'Delete this memory?',
            ),
            content: Text(
              'Are you sure you want to delete '
              '"${recording.name}"?\n\n'
              'The locally saved audio and its '
              'personal note will be removed. '
              'This action cannot be undone '
              'within SoundScope.',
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
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                ),
                onPressed: () => Navigator.pop(
                  dialogContext,
                  true,
                ),
                child: const Text('Delete recording'),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      // Stop playback before removing the file.

      await _player.stop();

      if (!mounted) return;

      setState(() {
        _playingId = null;
      });

      await _storageService.deleteRecording(
        recording,
      );

      await _loadRecordings();

      _showMessage('Recording deleted.');
    } catch (e) {
      debugPrint(
        'Deleting recording failed: ${e.runtimeType}',
      );

      await _loadRecordings();

      _showMessage(
        'Unable to completely delete this recording.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Resource cleanup
  // --------------------------------------------------

  @override
  void dispose() {
    _searchController.dispose();

    _playerSubscription?.cancel();

    _player.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // Main page
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final recordings = _filteredRecordings;

    return PopScope(
      canPop: !_isBusy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Memories'),
          actions: [
            IconButton(
              tooltip: 'Refresh recordings',
              onPressed: _isLoading || _isBusy ? null : _loadRecordings,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              if (!_isBusy && !_isLoading) {
                await _loadRecordings();
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Little moments, lasting memories.',
                  style: theme.textTheme.headlineMedium,
                ),

                const SizedBox(height: 8),

                Text(
                  'Keep the moments that mean '
                  'the most to you.',
                  style: theme.textTheme.bodyLarge,
                ),

                const SizedBox(height: 24),

                // Summary cards

                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        context,
                        icon: Icons.audio_file_outlined,
                        count: _recordings.length,
                        label: 'Saved recordings',
                        background: colors.primaryContainer,
                        foreground: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        context,
                        icon: Icons.favorite_border,
                        count: _favoriteCount,
                        label: 'Special memories',
                        background: colors.secondaryContainer,
                        foreground: colors.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Search

                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search your recordings',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();

                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                // Filters

                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All memories'),
                      selected: !_favoritesOnly,
                      onSelected: (_) {
                        setState(() {
                          _favoritesOnly = false;
                        });
                      },
                    ),
                    ChoiceChip(
                      avatar: const Icon(
                        Icons.favorite_border,
                        size: 18,
                      ),
                      label: const Text('Favorites'),
                      selected: _favoritesOnly,
                      onSelected: (_) {
                        setState(() {
                          _favoritesOnly = true;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                _buildPregnancyFilters(context),

                const SizedBox(height: 20),

                // Loading, error and empty states

                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_errorMessage != null)
                  _buildEmptyState(
                    context,
                    icon: Icons.error_outline,
                    title: 'Unable to load memories',
                    message: _errorMessage!,
                    showRetry: true,
                  )
                else if (recordings.isEmpty)
                  _buildEmptyState(
                    context,
                    icon: Icons.folder_open_outlined,
                    title: _recordings.isEmpty
                        ? 'No memories yet'
                        : 'No matching memories',
                    message: _recordings.isEmpty
                        ? 'Your saved audio recordings '
                            'will appear here.'
                        : 'Try a different search '
                            'or filter.',
                  )
                else
                  ...recordings.map(
                    (recording) => _buildRecordingCard(
                      context,
                      recording,
                    ),
                  ),

                const SizedBox(height: 24),

                // Privacy notice

                Card(
                  color: colors.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your personal memories '
                            'are stored locally by '
                            'SoundScope. They are not '
                            'automatically submitted '
                            'to a research study.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // Summary card
  // --------------------------------------------------

  Widget _buildSummaryCard(
    BuildContext context, {
    required IconData icon,
    required int count,
    required String label,
    required Color background,
    required Color foreground,
  }) {
    final theme = Theme.of(context);

    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(height: 12),
            Text(
              '$count',
              style: theme.textTheme.headlineLarge?.copyWith(color: foreground),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // Individual recording card
  // --------------------------------------------------

  Widget _buildRecordingCard(
    BuildContext context,
    AudioRecording recording,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isPlaying = _playingId == recording.id;
    final isAnalysisExpanded = _expandedAnalysisId == recording.id;

    return Card(
      key: ValueKey(recording.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Play and stop button

                IconButton.filledTonal(
                  tooltip: isPlaying ? 'Stop playback' : 'Play recording',
                  onPressed: _isBusy ? null : () => _playRecording(recording),
                  icon: Icon(
                    isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  ),
                ),

                const SizedBox(width: 12),

                // Recording information

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recording.name,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDate(
                          recording.createdAt,
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${recording.durationSourceLabel}: '
                        '${_formatDuration(recording.effectiveDuration)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                // Favorite button

                IconButton(
                  tooltip: recording.isFavorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  onPressed: _isBusy ? null : () => _toggleFavorite(recording),
                  icon: Icon(
                    recording.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: recording.isFavorite
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),

                // Recording options

                PopupMenuButton<String>(
                  enabled: !_isBusy,
                  tooltip: 'Recording options',
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await _editRecording(recording);
                    } else if (value == 'associations') {
                      await _manageAssociations(recording);
                    } else if (value == 'delete') {
                      await _deleteRecording(recording);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined),
                          SizedBox(width: 12),
                          Text('Rename or edit note'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'associations',
                      child: Row(
                        children: [
                          Icon(Icons.folder_shared_outlined),
                          SizedBox(width: 12),
                          Text('Manage associations'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: colors.error,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Delete recording',
                            style: TextStyle(
                              color: colors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildRecordingAssociations(recording),

            // Playback progress

            if (isPlaying) ...[
              const SizedBox(height: 16),
              StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, snapshot) {
                  final position = snapshot.data ?? Duration.zero;

                  final duration = recording.hasMeasuredDuration
                      ? recording.effectiveDuration
                      : _player.duration ?? recording.effectiveDuration;

                  final progress = duration.inMilliseconds > 0
                      ? (position.inMilliseconds / duration.inMilliseconds)
                          .clamp(0.0, 1.0)
                          .toDouble()
                      : 0.0;

                  return Column(
                    children: [
                      LinearProgressIndicator(
                        value: progress,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(position),
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            _formatDuration(duration),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],

            // On-demand audio analysis

            const SizedBox(height: 8),

            TextButton.icon(
              onPressed: () {
                setState(() {
                  _expandedAnalysisId =
                      isAnalysisExpanded ? null : recording.id;
                });
              },
              icon: Icon(
                isAnalysisExpanded ? Icons.expand_less : Icons.graphic_eq,
              ),
              label: Text(
                isAnalysisExpanded
                    ? 'Hide audio analysis'
                    : 'View audio analysis',
              ),
            ),

            if (isAnalysisExpanded)
              SavedAudioAnalysis(
                key: ValueKey(
                  'analysis-${recording.id}',
                ),
                recording: recording,
                storageService: _storageService,
                positionStream: _player.positionStream,
                playbackDuration: isPlaying ? _player.duration : null,
                isPlaying: isPlaying,
              ),

            // Personal note

            if (recording.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.notes_outlined,
                    color: colors.onSurfaceVariant,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      recording.notes,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // Empty and error states
  // --------------------------------------------------

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    bool showRetry = false,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 40,
        horizontal: 16,
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 56,
            color: colors.primary,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (showRetry) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _isBusy ? null : _loadRecordings,
              child: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}

// --------------------------------------------------
// Edit memory dialog
// --------------------------------------------------

class _EditMemoryDialog extends StatefulWidget {
  final AudioRecording recording;
  final String defaultName;

  const _EditMemoryDialog({
    required this.recording,
    required this.defaultName,
  });

  @override
  State<_EditMemoryDialog> createState() => _EditMemoryDialogState();
}

class _EditMemoryDialogState extends State<_EditMemoryDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.recording.name,
    );

    _notesController = TextEditingController(
      text: widget.recording.notes,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit your memory'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Recording name',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 4,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Personal note',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Leaving the name blank will restore '
              'the original recording date and time.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameController.text.trim();

            Navigator.pop(
              context,
              widget.recording.copyWith(
                name: name.isEmpty ? widget.defaultName : name,
                notes: _notesController.text.trim(),
              ),
            );
          },
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}

// --------------------------------------------------
// Memory association dialog
// --------------------------------------------------

class _MemoryAssociationResult {
  final String? pregnancyId;
  final List<String> babyIds;

  const _MemoryAssociationResult({
    required this.pregnancyId,
    required this.babyIds,
  });
}

class _MemoryAssociationDialog extends StatefulWidget {
  final AudioRecording recording;
  final List<PregnancyProfile> pregnancies;

  const _MemoryAssociationDialog({
    required this.recording,
    required this.pregnancies,
  });

  @override
  State<_MemoryAssociationDialog> createState() =>
      _MemoryAssociationDialogState();
}

class _MemoryAssociationDialogState extends State<_MemoryAssociationDialog> {
  String? _pregnancyId;

  final Set<String> _babyIds = {};

  @override
  void initState() {
    super.initState();

    final existingId = widget.recording.pregnancyId;

    if (widget.pregnancies.any(
      (pregnancy) => pregnancy.id == existingId,
    )) {
      _pregnancyId = existingId;

      final pregnancy = _selectedPregnancy;

      if (pregnancy != null) {
        final validIds = pregnancy.babies.map((baby) => baby.id).toSet();

        _babyIds.addAll(
          widget.recording.babyIds.where(
            validIds.contains,
          ),
        );
      }
    }
  }

  PregnancyProfile? get _selectedPregnancy {
    for (final pregnancy in widget.pregnancies) {
      if (pregnancy.id == _pregnancyId) {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pregnancy = _selectedPregnancy;

    return AlertDialog(
      icon: const Icon(
        Icons.folder_shared_outlined,
      ),
      title: const Text(
        'Manage memory associations',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.recording.name,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose where you would like to '
              'organize this memory.',
            ),
            const SizedBox(height: 16),
            if (widget.recording.pregnancyId != null &&
                !widget.pregnancies.any(
                  (item) => item.id == widget.recording.pregnancyId,
                )) ...[
              const Text(
                'The original pregnancy profile is '
                'unavailable. Saving changes will '
                'replace its existing associations.',
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<String>(
              key: ValueKey(_pregnancyId),
              initialValue: _pregnancyId ?? '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pregnancy',
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('No pregnancy association'),
                ),
                ...widget.pregnancies.map(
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
                  _pregnancyId = value == null || value.isEmpty ? null : value;

                  _babyIds.clear();
                });
              },
            ),
            if (pregnancy != null && pregnancy.babies.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Baby associations (optional)',
                style: theme.textTheme.titleSmall,
              ),
              ...pregnancy.babies.map(
                (baby) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(baby.displayName),
                  subtitle:
                      baby.isArchived ? const Text('Archived profile') : null,
                  value: _babyIds.contains(baby.id),
                  onChanged: (selected) {
                    setState(() {
                      if (selected == true) {
                        _babyIds.add(baby.id);
                      } else {
                        _babyIds.remove(baby.id);
                      }
                    });
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Changing associations does not delete '
              'or duplicate your audio recording, '
              'personal notes, or favorite status.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Baby labels are for organizing memories. '
              'They do not identify which baby '
              'produced a recorded sound.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              _MemoryAssociationResult(
                pregnancyId: _pregnancyId,
                babyIds: List<String>.unmodifiable(
                  _babyIds,
                ),
              ),
            );
          },
          child: const Text('Save changes'),
        ),
      ],
    );
  }
}
