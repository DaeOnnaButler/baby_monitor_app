import 'package:flutter/material.dart';

import '../../models/pregnancy_preferences.dart';
import '../../services/pregnancy_preferences_service.dart';

class PregnancyPreferencesPage extends StatefulWidget {
  const PregnancyPreferencesPage({super.key});

  @override
  State<PregnancyPreferencesPage> createState() =>
      _PregnancyPreferencesPageState();
}

class _PregnancyPreferencesPageState extends State<PregnancyPreferencesPage> {
  final PregnancyPreferencesService _service = PregnancyPreferencesService();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  // ---------------------------------------------
  // Load saved preferences
  // ---------------------------------------------

  Future<void> _loadPreferences() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _service.loadPreferences();
    } catch (_) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------
  // Save updated preferences
  // ---------------------------------------------

  Future<void> _savePreferences(
    PregnancyPreferences preferences,
  ) async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _service.savePreferences(preferences);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your preferences could not be saved. '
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

  // ---------------------------------------------
  // Pause pregnancy updates
  // ---------------------------------------------

  Future<void> _changePauseStatus(
    PregnancyPreferences preferences,
    bool pause,
  ) async {
    if (!pause) {
      await _savePreferences(
        preferences.copyWith(
          pausePregnancyUpdates: false,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Pause pregnancy updates?'),
          content: const Text(
            'Pregnancy updates, size comparisons, '
            'developmental information, and countdowns '
            'will be hidden from supported pages.\n\n'
            'Your personal information and saved memories '
            'will not be deleted. You can resume updates '
            'whenever you choose.\n\n'
            'This does not change research participation '
            'or monitoring permissions.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Pause updates'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await _savePreferences(
      preferences.copyWith(
        pausePregnancyUpdates: true,
      ),
    );
  }

  // ---------------------------------------------
  // Main interface
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pregnancy Preferences'),
        ),
        body: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _hasError
                  ? _buildErrorState()
                  : ValueListenableBuilder<PregnancyPreferences>(
                      valueListenable: _service.preferencesNotifier,
                      builder: (context, preferences, child) {
                        return _buildPreferences(preferences);
                      },
                    ),
        ),
      ),
    );
  }

  Widget _buildPreferences(
    PregnancyPreferences preferences,
  ) {
    final theme = Theme.of(context);

    final paused = preferences.pausePregnancyUpdates;

    final canChange = !_isSaving && !paused;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Your pregnancy, your pace.',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Personalize your SoundScope experience in '
          'a way that feels comfortable for you. '
          'You can change these preferences at any time.',
        ),
        const SizedBox(height: 24),
        if (_isSaving)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(),
          ),
        _buildPauseCard(preferences),
        const SizedBox(height: 24),
        Text(
          'Pregnancy display preferences',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _buildPreferenceSwitch(
                icon: Icons.eco_outlined,
                title: 'Baby size comparisons',
                description: 'Show approximate weekly size comparisons '
                    'using fruits, vegetables, and everyday objects.',
                value: preferences.showSizeComparisons,
                enabled: canChange,
                onChanged: (value) {
                  _savePreferences(
                    preferences.copyWith(
                      showSizeComparisons: value,
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _buildPreferenceSwitch(
                icon: Icons.menu_book_outlined,
                title: 'Developmental information',
                description: 'Show general educational information '
                    'about pregnancy and fetal development.',
                value: preferences.showDevelopmentInformation,
                enabled: canChange,
                onChanged: (value) {
                  _savePreferences(
                    preferences.copyWith(
                      showDevelopmentInformation: value,
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _buildPreferenceSwitch(
                icon: Icons.calendar_month_outlined,
                title: 'Pregnancy progress',
                description: 'Show estimated pregnancy weeks, '
                    'trimester, progress, and due date countdown.',
                value: preferences.showPregnancyProgress,
                enabled: canChange,
                onChanged: (value) {
                  _savePreferences(
                    preferences.copyWith(
                      showPregnancyProgress: value,
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              _buildPreferenceSwitch(
                icon: Icons.card_giftcard_outlined,
                title: 'Weekly keepsakes',
                description: 'Save your preference for the upcoming '
                    'weekly collectible illustrations feature.',
                value: preferences.showWeeklyKeepsakes,
                enabled: canChange,
                onChanged: (value) {
                  _savePreferences(
                    preferences.copyWith(
                      showWeeklyKeepsakes: value,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        if (paused) ...[
          const SizedBox(height: 12),
          Text(
            'Your individual preferences are preserved '
            'while pregnancy updates are paused.',
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 24),
        _buildReassuranceCard(),
        const SizedBox(height: 16),
        _buildPrivacyCard(),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Made for your journey.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Individual preference switches
  // ---------------------------------------------

  Widget _buildPreferenceSwitch({
    required IconData icon,
    required String title,
    required String description,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      secondary: Icon(icon),
      title: Text(title),
      subtitle: Text(description),
      value: value,
      onChanged: enabled ? onChanged : null,
    );
  }

  // ---------------------------------------------
  // Pause updates card
  // ---------------------------------------------

  Widget _buildPauseCard(
    PregnancyPreferences preferences,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: SwitchListTile(
          secondary: const Icon(
            Icons.pause_circle_outline,
          ),
          title: const Text(
            'Pause pregnancy updates',
          ),
          subtitle: Text(
            preferences.pausePregnancyUpdates
                ? 'Updates are paused. Resume whenever '
                    'you feel ready.'
                : 'Take a break from pregnancy-related '
                    'updates whenever you need to.',
          ),
          value: preferences.pausePregnancyUpdates,
          onChanged: _isSaving
              ? null
              : (value) {
                  _changePauseStatus(
                    preferences,
                    value,
                  );
                },
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Developmental reassurance
  // ---------------------------------------------

  Widget _buildReassuranceCard() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.favorite_border,
              color: colors.primary,
              size: 30,
            ),
            const SizedBox(height: 12),
            Text(
              'Every baby is unique',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'Every baby grows and develops at their own '
              'pace, and every pregnancy is different. '
              'The size comparisons and developmental '
              'milestones shown in SoundScope are general '
              'estimates intended for educational purposes.',
            ),
            const SizedBox(height: 12),
            const Text(
              'Your baby may not match these illustrations '
              'exactly, and that alone does not mean '
              'something is wrong.',
            ),
            const SizedBox(height: 12),
            const Text(
              'These comparisons are not a measure of your '
              'baby’s health or development. If you have '
              'concerns, your healthcare provider can offer '
              'guidance specific to your pregnancy.',
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Privacy information
  // ---------------------------------------------

  Widget _buildPrivacyCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.privacy_tip_outlined),
            SizedBox(height: 12),
            Text(
              'Your preferences are your choice',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'These settings control your pregnancy '
              'display experience. They do not change '
              'research consent, monitoring permissions, '
              'or your saved audio memories.',
            ),
            SizedBox(height: 8),
            Text(
              'Preferences are currently saved locally '
              'on this device.',
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Error state
  // ---------------------------------------------

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'Your preferences could not be loaded.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadPreferences,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
