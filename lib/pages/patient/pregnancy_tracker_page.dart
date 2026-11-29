import 'package:flutter/material.dart';

import '../../data/pregnancy_week_data.dart';
import '../../models/patient_profile.dart';
import '../../models/pregnancy_preferences.dart';
import '../../services/profile_storage_service.dart';
import '../../services/pregnancy_preferences_service.dart';
import '../../services/pregnancy_service.dart';
import '../../widgets/pregnancy_progress_card.dart';

import '../settings/pregnancy_preferences_page.dart';
import 'edit_profile_page.dart';

class PregnancyTrackerPage extends StatefulWidget {
  const PregnancyTrackerPage({super.key});

  @override
  State<PregnancyTrackerPage> createState() => _PregnancyTrackerPageState();
}

class _PregnancyTrackerPageState extends State<PregnancyTrackerPage> {
  final ProfileStorageService _profileService = ProfileStorageService();

  final PregnancyPreferencesService _preferencesService =
      PregnancyPreferencesService();

  bool _isLoading = true;
  bool _hasError = false;

  int? _selectedWeek;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ---------------------------------------------
  // Load profile and pregnancy preferences
  // ---------------------------------------------

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _profileService.loadProfile();
      await _preferencesService.loadPreferences();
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
  // Open pregnancy preferences
  // ---------------------------------------------

  Future<void> _openPreferences() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PregnancyPreferencesPage(),
      ),
    );

    if (!mounted) return;

    setState(() {
      _selectedWeek = null;
    });
  }

  // ---------------------------------------------
  // Edit patient profile
  // ---------------------------------------------

  Future<void> _editProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditProfilePage(
          profile: _profileService.currentProfile,
        ),
      ),
    );

    if (!mounted) return;

    setState(() {
      _selectedWeek = null;
    });
  }

  // ---------------------------------------------
  // Main page
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Pregnancy Journey'),
        actions: [
          IconButton(
            tooltip: 'Pregnancy preferences',
            onPressed: _openPreferences,
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _hasError
                ? _buildErrorState()
                : ValueListenableBuilder<PatientProfile>(
                    valueListenable: _profileService.profileNotifier,
                    builder: (context, profile, child) {
                      return ValueListenableBuilder<PregnancyPreferences>(
                        valueListenable:
                            _preferencesService.preferencesNotifier,
                        builder: (context, preferences, child) {
                          return _buildTracker(
                            profile,
                            preferences,
                          );
                        },
                      );
                    },
                  ),
      ),
    );
  }

  // ---------------------------------------------
  // Pregnancy tracker content
  // ---------------------------------------------

  Widget _buildTracker(
    PatientProfile profile,
    PregnancyPreferences preferences,
  ) {
    final theme = Theme.of(context);

    final currentWeek = PregnancyService.currentWeek(profile);

    final paused = preferences.pausePregnancyUpdates;

    final showProgress = preferences.displayPregnancyProgress;

    final showComparisons = preferences.displaySizeComparisons;

    final showDevelopment = !paused && preferences.showDevelopmentInformation;

    final showWeeklyContent =
        !paused && currentWeek != null && (showComparisons || showDevelopment);

    final selectedWeek =
        showProgress ? (_selectedWeek ?? currentWeek ?? 0) : (currentWeek ?? 0);

    final weekData = PregnancyWeekData.getWeek(selectedWeek);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PregnancyProgressCard(
          profile: profile,
          preferences: preferences,
          onEditProfile: _editProfile,
          onOpenPreferences: _openPreferences,
        ),
        if (showWeeklyContent) ...[
          const SizedBox(height: 24),
          if (showProgress) ...[
            Text(
              'Explore your pregnancy',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _buildWeekNavigator(
              selectedWeek,
              currentWeek,
            ),
            const SizedBox(height: 16),
          ],
          if (showComparisons &&
              selectedWeek >= 4 &&
              selectedWeek <= 40 &&
              weekData.sizeComparison != 'Not available') ...[
            _buildComparisonCard(
              illustration: weekData.illustration,
              comparison: weekData.sizeComparison,
            ),
            const SizedBox(height: 16),
          ],
          if (showDevelopment) ...[
            _buildInformationCard(
              icon: Icons.child_care_outlined,
              title: 'Baby development',
              description: weekData.babyDevelopment,
            ),
            const SizedBox(height: 12),
            _buildInformationCard(
              icon: Icons.favorite_border,
              title: 'Changes you may experience',
              description: weekData.maternalChanges,
            ),
            const SizedBox(height: 12),
            _buildInformationCard(
              icon: Icons.spa_outlined,
              title: 'A moment for yourself',
              description: weekData.wellnessTip,
            ),
            const SizedBox(height: 16),
          ],
          _buildReassuranceCard(),
        ],
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _openPreferences,
          icon: const Icon(Icons.tune),
          label: const Text(
            'Manage pregnancy preferences',
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ---------------------------------------------
  // Week-by-week navigation
  // ---------------------------------------------

  Widget _buildWeekNavigator(
    int selectedWeek,
    int currentWeek,
  ) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: selectedWeek > 0
                      ? () {
                          setState(() {
                            _selectedWeek = selectedWeek - 1;
                          });
                        }
                      : null,
                  icon: const Icon(
                    Icons.chevron_left,
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'Week $selectedWeek',
                        style: theme.textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selectedWeek == currentWeek
                            ? 'Your estimated current week'
                            : 'Exploring another week',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: selectedWeek < 42
                      ? () {
                          setState(() {
                            _selectedWeek = selectedWeek + 1;
                          });
                        }
                      : null,
                  icon: const Icon(
                    Icons.chevron_right,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Slider(
              value: selectedWeek.toDouble(),
              min: 0,
              max: 42,
              divisions: 42,
              label: 'Week $selectedWeek',
              onChanged: (value) {
                setState(() {
                  _selectedWeek = value.round();
                });
              },
            ),
            if (selectedWeek != currentWeek)
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedWeek = null;
                  });
                },
                icon: const Icon(Icons.today),
                label: const Text(
                  'Return to my current week',
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Weekly size comparison
  // ---------------------------------------------

  Widget _buildComparisonCard({
    required String illustration,
    required String comparison,
  }) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'A little size comparison',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              illustration,
              style: const TextStyle(fontSize: 100),
            ),
            const SizedBox(height: 20),
            Text(
              comparison,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'An approximate educational comparison, '
              'not an actual measurement of your baby.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _openPreferences,
              child: const Text(
                'Prefer not to see comparisons?',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Educational information card
  // ---------------------------------------------

  Widget _buildInformationCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              description,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Developmental reassurance
  // ---------------------------------------------

  Widget _buildReassuranceCard() {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.favorite_border,
              color: theme.colorScheme.primary,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              'Every baby is unique',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'Every baby grows and develops at their '
              'own pace, and every pregnancy is different. '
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
              'These comparisons are not a measure of '
              'your baby’s health or development. If you '
              'have concerns, your healthcare provider '
              'can offer guidance specific to your pregnancy.',
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Loading error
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
              'Your pregnancy information could '
              'not be loaded.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loadData,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
