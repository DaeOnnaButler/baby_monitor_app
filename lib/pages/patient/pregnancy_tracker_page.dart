import 'package:flutter/material.dart';

import '../../data/pregnancy_week_data.dart';

import '../../models/patient_profile.dart';
import '../../models/pregnancy_profile.dart';
import '../../models/pregnancy_preferences.dart';
import '../../models/pregnancy_storage_state.dart';

import '../../services/profile_storage_service.dart';
import '../../services/pregnancy_preferences_service.dart';
import '../../services/pregnancy_storage_service.dart';
import '../../services/pregnancy_service.dart';

import '../../widgets/pregnancy_progress_card.dart';

import '../settings/pregnancy_preferences_page.dart';

import 'edit_profile_page.dart';
import 'pregnancy_management_page.dart';

class PregnancyTrackerPage extends StatefulWidget {
  const PregnancyTrackerPage({super.key});

  @override
  State<PregnancyTrackerPage> createState() => _PregnancyTrackerPageState();
}

class _PregnancyTrackerPageState extends State<PregnancyTrackerPage>
    with WidgetsBindingObserver {
  final ProfileStorageService _profileService = ProfileStorageService();

  final PregnancyPreferencesService _preferencesService =
      PregnancyPreferencesService();

  final PregnancyStorageService _pregnancyStorage = PregnancyStorageService();

  bool _isLoading = true;
  bool _hasError = false;

  int? _selectedWeek;
  String? _selectedPregnancyId;

  // ---------------------------------------------
  // Initialization
  // ---------------------------------------------

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------
  // Load saved information
  // ---------------------------------------------

  Future<void> _loadData({
    bool forceReload = false,
  }) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _selectedWeek = null;
      _selectedPregnancyId = null;
    });

    try {
      await _profileService.loadProfile(
        forceReload: forceReload,
      );

      await _preferencesService.loadPreferences(
        forceReload: forceReload,
      );

      await _pregnancyStorage.loadPregnancies(
        forceReload: forceReload,
      );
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
  // Reset selected pregnancy week
  // ---------------------------------------------

  void _resetSelectedWeek() {
    if (!mounted) return;

    setState(() {
      _selectedWeek = null;
      _selectedPregnancyId = null;
    });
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

    _resetSelectedWeek();
  }

  // ---------------------------------------------
  // Open pregnancy management
  // ---------------------------------------------

  Future<void> _openPregnancyManagement() async {
    if (!_pregnancyStorage.legacyMigrationCompleted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PregnancyManagementPage(),
      ),
    );

    _resetSelectedWeek();
  }

  // ---------------------------------------------
  // Legacy profile editing
  //
  // Available only before migration.
  // ---------------------------------------------

  Future<void> _editLegacyProfile() async {
    if (_pregnancyStorage.legacyMigrationCompleted) {
      await _openPregnancyManagement();
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditProfilePage(
          profile: _profileService.currentProfile,
        ),
      ),
    );

    _resetSelectedWeek();
  }

  // ---------------------------------------------
  // Main interface
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Pregnancy Journey',
        ),
        actions: [
          IconButton(
            tooltip: 'Pregnancy preferences',
            onPressed: _isLoading || _hasError ? null : _openPreferences,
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
                        builder: (
                          context,
                          preferences,
                          child,
                        ) {
                          return ValueListenableBuilder<PregnancyStorageState>(
                            valueListenable: _pregnancyStorage.stateNotifier,
                            builder: (
                              context,
                              pregnancyState,
                              child,
                            ) {
                              if (!pregnancyState.isLoaded) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }

                              return _buildTracker(
                                profile,
                                preferences,
                                pregnancyState,
                              );
                            },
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
    PregnancyStorageState pregnancyState,
  ) {
    final theme = Theme.of(context);

    final migrationCompleted = pregnancyState.legacyMigrationCompleted;

    final currentPregnancy = pregnancyState.currentPregnancy;

    // Use only one pregnancy source at a time.
    // Never fall back to an old pregnancy after
    // migration has completed.

    final Object? pregnancySource =
        migrationCompleted ? currentPregnancy : profile;

    final pregnancyId =
        migrationCompleted ? currentPregnancy?.id : 'legacy-pregnancy';

    final effectivePreferences = migrationCompleted
        ? preferences.effectiveFor(currentPregnancy)
        : preferences;

    final hasActivePregnancy = migrationCompleted
        ? currentPregnancy?.allowsPregnancyUpdates == true
        : profile.hasDueDate;

    final updatesAllowed =
        hasActivePregnancy && !effectivePreferences.pausePregnancyUpdates;

    final currentDate = DateTime.now();

    final currentWeek = updatesAllowed
        ? PregnancyService.currentWeek(
            pregnancySource,
            currentDate: currentDate,
          )
        : null;

    final showProgress =
        updatesAllowed && effectivePreferences.displayPregnancyProgress;

    final showComparisons =
        updatesAllowed && effectivePreferences.displaySizeComparisons;

    final showDevelopment =
        updatesAllowed && effectivePreferences.displayDevelopmentInformation;

    final showWeeklyContent =
        currentWeek != null && (showComparisons || showDevelopment);

    // Reset the selected week logically when
    // switching to a different pregnancy.

    final rememberedWeek =
        _selectedPregnancyId == pregnancyId ? _selectedWeek : null;

    final selectedWeek = showProgress
        ? (rememberedWeek ?? currentWeek ?? 0)
        : (currentWeek ?? 0);

    final weekData = PregnancyWeekData.getWeek(selectedWeek);

    final isMultiplePregnancy = currentPregnancy?.isMultiplePregnancy ?? false;

    return RefreshIndicator(
      onRefresh: () => _loadData(
        forceReload: true,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          // ---------------------------------
          // Current pregnancy overview
          // ---------------------------------

          PregnancyProgressCard(
            profile: migrationCompleted ? null : profile,
            pregnancy: migrationCompleted ? currentPregnancy : null,
            preferences: preferences,
            onEditProfile: migrationCompleted ? null : _editLegacyProfile,
            onOpenPreferences: _openPreferences,
            onManagePregnancy:
                migrationCompleted ? _openPregnancyManagement : null,
          ),

          // ---------------------------------
          // Baby profiles
          // ---------------------------------

          if (migrationCompleted &&
              currentPregnancy != null &&
              updatesAllowed &&
              showProgress &&
              currentPregnancy.activeBabies.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildBabyProfilesCard(
              currentPregnancy,
            ),
          ],

          // ---------------------------------
          // Weekly educational information
          // ---------------------------------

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
                pregnancyId,
              ),
              const SizedBox(height: 16),
            ],

            // Display the current comparison in
            // the overview card only. Show another
            // comparison when exploring a different
            // week to avoid duplicate information.

            if (showComparisons &&
                selectedWeek != currentWeek &&
                selectedWeek >= 4 &&
                selectedWeek <= 40 &&
                weekData.sizeComparison != 'Not available') ...[
              _buildComparisonCard(
                week: selectedWeek,
                illustration: weekData.illustration,
                comparison: weekData.sizeComparison,
                isMultiplePregnancy: isMultiplePregnancy,
              ),
              const SizedBox(height: 16),
            ],

            // ---------------------------------
            // Developmental information
            // ---------------------------------

            if (showDevelopment) ...[
              _buildInformationCard(
                icon: Icons.child_care_outlined,
                title: isMultiplePregnancy
                    ? 'General fetal development'
                    : 'Baby development',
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

            _buildReassuranceCard(
              isMultiplePregnancy: isMultiplePregnancy,
            ),
          ],

          const SizedBox(height: 24),

          // ---------------------------------
          // Pregnancy management
          // ---------------------------------

          if (migrationCompleted) ...[
            OutlinedButton.icon(
              onPressed: _openPregnancyManagement,
              icon: const Icon(
                Icons.settings_outlined,
              ),
              label: const Text(
                'Manage pregnancy and history',
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ---------------------------------
          // Pregnancy preferences
          // ---------------------------------

          OutlinedButton.icon(
            onPressed: _openPreferences,
            icon: const Icon(Icons.tune),
            label: const Text(
              'Manage pregnancy preferences',
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------------------------------------------
  // Baby profiles
  // ---------------------------------------------

  Widget _buildBabyProfilesCard(
    PregnancyProfile pregnancy,
  ) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Babies',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              pregnancy.pluralityLabel,
              style: theme.textTheme.bodyMedium,
            ),
            const Divider(height: 24),
            for (final baby in pregnancy.activeBabies)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.favorite_border,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                title: Text(
                  baby.displayName,
                ),
                subtitle: Text(
                  baby.hasNickname ? baby.label : 'Personal baby profile',
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'Baby profiles are personal identifiers. '
              'The educational pregnancy information '
              'shown here does not measure or evaluate '
              'each baby individually.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _openPregnancyManagement,
              icon: const Icon(
                Icons.edit_outlined,
              ),
              label: const Text(
                'Manage baby profiles',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Week-by-week navigation
  // ---------------------------------------------

  Widget _buildWeekNavigator(
    int selectedWeek,
    int currentWeek,
    String? pregnancyId,
  ) {
    final theme = Theme.of(context);

    void selectWeek(int week) {
      setState(() {
        _selectedWeek = week;
        _selectedPregnancyId = pregnancyId;
      });
    }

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
                      ? () => selectWeek(
                            selectedWeek - 1,
                          )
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
                      ? () => selectWeek(
                            selectedWeek + 1,
                          )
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
                selectWeek(value.round());
              },
            ),
            if (selectedWeek != currentWeek)
              TextButton.icon(
                onPressed: _resetSelectedWeek,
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
    required int week,
    required String illustration,
    required String comparison,
    required bool isMultiplePregnancy,
  }) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'Week $week size comparison',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              illustration,
              style: const TextStyle(
                fontSize: 100,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              comparison,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isMultiplePregnancy
                  ? 'An approximate educational '
                      'comparison, not an actual '
                      'measurement of any individual '
                      'baby.'
                  : 'An approximate educational '
                      'comparison, not an actual '
                      'measurement of your baby.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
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
        padding: const EdgeInsets.all(18),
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
            const SizedBox(height: 12),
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
  // Reassurance and educational disclaimer
  // ---------------------------------------------

  Widget _buildReassuranceCard({
    required bool isMultiplePregnancy,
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
                  Icons.favorite_border,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Every baby is unique',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Every baby grows and develops at their '
              'own pace, and every pregnancy is different.\n\n'
              'The size comparisons and developmental '
              'milestones shown in SoundScope are general '
              'estimates intended for educational purposes. '
              'Your baby may not match these illustrations '
              'exactly, and that alone does not mean '
              'something is wrong.\n\n'
              'These comparisons are not a measure of '
              'your baby’s health or development.',
            ),
            if (isMultiplePregnancy) ...[
              const SizedBox(height: 12),
              const Text(
                'Babies within the same pregnancy may '
                'grow differently. This tracker does not '
                'provide individual fetal growth '
                'measurements or assessments.',
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'If you have concerns, your healthcare '
              'provider can offer guidance specific '
              'to your pregnancy.',
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _openPreferences,
              icon: const Icon(Icons.tune),
              label: const Text(
                'Customize what you see',
              ),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your pregnancy '
              'information or preferences.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _loadData(
                forceReload: true,
              ),
              child: const Text(
                'Try again',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
