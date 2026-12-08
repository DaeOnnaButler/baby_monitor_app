import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/wellness_category.dart';
import '../../models/wellness_entry.dart';
import '../../models/wellness_storage_state.dart';

import '../../services/pregnancy_storage_service.dart';
import '../../services/wellness_storage_service.dart';

import '../../widgets/wellness/wellness_calendar_strip.dart';
import '../../widgets/wellness/wellness_category_card.dart';
import '../../widgets/wellness/wellness_entry_card.dart';

import 'wellness_entry_editor_page.dart';
import 'wellness_entry_details_page.dart';

class DailyLogPage extends StatefulWidget {
  const DailyLogPage({super.key});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  final _storage = WellnessStorageService();
  final _pregnancyStorage = PregnancyStorageService();

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  bool _isLoading = true;
  bool _hasError = false;
  bool _isOpeningPage = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData({
    bool forceReload = false,
  }) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _pregnancyStorage.loadPregnancies();

      await _storage.loadEntries(
        forceReload: forceReload,
      );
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
      SnackBar(
        content: Text(message),
      ),
    );
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = DateUtils.dateOnly(date);
    });
  }

  bool get _isToday {
    return DateUtils.isSameDay(
      _selectedDate,
      DateTime.now(),
    );
  }

  String get _entriesHeading {
    if (_isToday) {
      return "Today's entries";
    }

    return 'Entries for '
        '${DateFormat.MMMMd().format(_selectedDate)}';
  }

  String? _pregnancyName(WellnessEntry entry) {
    final pregnancyId = entry.pregnancyId;

    if (pregnancyId == null) {
      return null;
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

  Future<void> _openEditor({
    WellnessCategory? category,
  }) async {
    if (_isOpeningPage) return;

    setState(() {
      _isOpeningPage = true;
    });

    try {
      final saved = await Navigator.push<WellnessEntry>(
        context,
        MaterialPageRoute(
          builder: (context) => WellnessEntryEditorPage(
            initialDate: _selectedDate,
            initialCategory: category,
          ),
        ),
      );

      if (!mounted) return;

      if (saved != null) {
        final date = DateTime.parse(
          saved.calendarDate,
        );

        setState(() {
          _selectedDate = DateUtils.dateOnly(date);
        });

        _showMessage('Wellness entry saved.');
      }
    } catch (_) {
      _showMessage(
        'Unable to open the wellness check-in.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningPage = false;
        });
      }
    }
  }

  Future<void> _openEntry(
    WellnessEntry entry,
  ) async {
    if (_isOpeningPage) return;

    setState(() {
      _isOpeningPage = true;
    });

    try {
      final deleted = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => WellnessEntryDetailsPage(
            entryId: entry.id,
          ),
        ),
      );

      if (!mounted) return;

      if (deleted == true) {
        _showMessage('Wellness entry deleted.');
      }
    } catch (_) {
      _showMessage(
        'Unable to open this wellness entry.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningPage = false;
        });
      }
    }
  }

  Widget _buildIntroduction() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your wellness journey',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'A little space to check in with yourself, '
          'at your own pace.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'There is no requirement to log every day. '
          'Share only what you feel comfortable recording.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildCalendar(
    WellnessStorageState state,
  ) {
    final loggedDates =
        state.entries.map((entry) => entry.calendarDate).toSet();

    return WellnessCalendarStrip(
      selectedDate: _selectedDate,
      loggedDates: loggedDates,
      onDateSelected: _selectDate,
    );
  }

  Widget _buildGuidedCheckInCard() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primary,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ExcludeSemantics(
              child: Text(
                '💜',
                style: TextStyle(fontSize: 38),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Take a moment for yourself',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Check in with your emotions, rest, '
              'physical wellness and more. '
              'Every question is optional.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Logging for '
              '${DateFormat.yMMMd().format(_selectedDate)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onPrimary,
                  foregroundColor: colors.primary,
                  minimumSize: const Size(0, 50),
                ),
                onPressed: _isOpeningPage ? null : () => _openEditor(),
                icon: const Icon(
                  Icons.edit_note_rounded,
                ),
                label: const Text(
                  'Start guided check-in',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryShortcuts() {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick check-in',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          'Start with whichever category '
          'you would like to record.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScaler = MediaQuery.textScalerOf(context);

            final largeText = textScaler.scale(16) > 20;

            final columns = constraints.maxWidth < 300 || largeText
                ? 1
                : constraints.maxWidth >= 700
                    ? 3
                    : 2;

            const spacing = 12.0;

            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: WellnessCategory.values.map(
                (category) {
                  return SizedBox(
                    width: width,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 180,
                      ),
                      child: WellnessCategoryCard(
                        category: category,
                        onTap: () {
                          if (!_isOpeningPage) {
                            _openEditor(
                              category: category,
                            );
                          }
                        },
                      ),
                    ),
                  );
                },
              ).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildEmptyEntries() {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.auto_stories_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No wellness entries',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _isToday
                  ? 'You haven’t recorded anything '
                      'today. You can check in whenever '
                      'you feel ready.'
                  : 'There are no saved entries '
                      'for this date.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _isOpeningPage ? null : () => _openEditor(),
              icon: const Icon(Icons.add),
              label: const Text('Add wellness entry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntries(
    WellnessStorageState state,
  ) {
    final theme = Theme.of(context);

    final entries = state.getEntriesForDate(
      _selectedDate,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _entriesHeading,
                style: theme.textTheme.titleLarge,
              ),
            ),
            Text(
              '${entries.length} '
              '${entries.length == 1 ? 'entry' : 'entries'}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          _buildEmptyEntries()
        else
          ...entries.map(
            (entry) => WellnessEntryCard(
              key: ValueKey(entry.id),
              entry: entry,
              pregnancyName: _pregnancyName(entry),
              onTap: () => _openEntry(entry),
            ),
          ),
      ],
    );
  }

  Widget _buildPrivacyNotice() {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lock_outline,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your personal wellness space',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Wellness entries are stored locally '
                    'on this device and are not '
                    'automatically shared with researchers '
                    'or healthcare providers.',
                  ),
                  SizedBox(height: 8),
                  Text(
                    'App-level encryption and secure '
                    'account storage are not yet '
                    'implemented. Use fictional '
                    'information during prototype testing.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(
    WellnessStorageState state,
  ) {
    return RefreshIndicator(
      onRefresh: () => _loadData(
        forceReload: true,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildIntroduction(),
          const SizedBox(height: 20),
          _buildCalendar(state),
          const SizedBox(height: 16),
          _buildGuidedCheckInCard(),
          const SizedBox(height: 24),
          _buildEntries(state),
          const SizedBox(height: 24),
          _buildCategoryShortcuts(),
          const SizedBox(height: 24),
          _buildPrivacyNotice(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildError() {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Unable to load your wellness log',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Your saved information could not '
              'be loaded. Please try again before '
              'creating or editing entries.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _loadData(
                forceReload: true,
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Log'),
        actions: [
          IconButton(
            tooltip: 'Refresh wellness log',
            onPressed: _isLoading || _isOpeningPage
                ? null
                : () => _loadData(
                      forceReload: true,
                    ),
            icon: const Icon(Icons.refresh),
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
                : ValueListenableBuilder(
                    valueListenable: _pregnancyStorage.stateNotifier,
                    builder: (
                      context,
                      pregnancyState,
                      child,
                    ) {
                      return ValueListenableBuilder<WellnessStorageState>(
                        valueListenable: _storage.stateNotifier,
                        builder: (
                          context,
                          state,
                          child,
                        ) {
                          return _buildDashboard(state);
                        },
                      );
                    },
                  ),
      ),
    );
  }
}
