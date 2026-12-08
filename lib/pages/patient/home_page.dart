import 'package:flutter/material.dart';

import '../../models/patient_profile.dart';
import '../../models/pregnancy_preferences.dart';
import '../../models/pregnancy_storage_state.dart';

import '../../services/profile_storage_service.dart';
import '../../services/pregnancy_preferences_service.dart';
import '../../services/pregnancy_storage_service.dart';

import '../../widgets/pregnancy_progress_card.dart';

import '../settings/pregnancy_preferences_page.dart';

import 'audio_monitor_page.dart';
import 'edit_profile_page.dart';
import 'pregnancy_tracker_page.dart';
import 'pregnancy_management_page.dart';

class HomePage extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const HomePage({
    super.key,
    required this.onNavigate,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final ProfileStorageService _profileService = ProfileStorageService();

  final PregnancyPreferencesService _preferencesService =
      PregnancyPreferencesService();

  final PregnancyStorageService _pregnancyService = PregnancyStorageService();

  bool _isLoading = true;
  bool _hasError = false;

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

  // Refresh date-based calculations when
  // the application resumes.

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
    });

    try {
      await _profileService.loadProfile(
        forceReload: forceReload,
      );

      await _preferencesService.loadPreferences(
        forceReload: forceReload,
      );

      await _pregnancyService.loadPregnancies(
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
  // Open pregnancy tracker
  // ---------------------------------------------

  Future<void> _openPregnancyTracker() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PregnancyTrackerPage(),
      ),
    );

    if (mounted) {
      setState(() {});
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

    if (mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------
  // Open pregnancy management
  // ---------------------------------------------

  Future<void> _openPregnancyManagement() async {
    // Do not expose the new pregnancy editor
    // until legacy migration has completed.

    if (!_pregnancyService.legacyMigrationCompleted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PregnancyManagementPage(),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------
  // Edit personal profile
  // ---------------------------------------------

  Future<void> _editProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditProfilePage(
          profile: _profileService.currentProfile,
          personalInformationOnly: _pregnancyService.legacyMigrationCompleted,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------
  // Open audio monitoring
  // ---------------------------------------------

  void _openAudioMonitor() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AudioMonitorPage(),
      ),
    );
  }

  // ---------------------------------------------
  // Main Home page
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SoundScope'),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<PatientProfile>(
          valueListenable: _profileService.profileNotifier,
          builder: (context, profile, child) {
            return ValueListenableBuilder<PregnancyPreferences>(
              valueListenable: _preferencesService.preferencesNotifier,
              builder: (context, preferences, child) {
                return ValueListenableBuilder<PregnancyStorageState>(
                  valueListenable: _pregnancyService.stateNotifier,
                  builder: (
                    context,
                    pregnancyState,
                    child,
                  ) {
                    return _buildHome(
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
  // Home page content
  // ---------------------------------------------

  Widget _buildHome(
    PatientProfile profile,
    PregnancyPreferences preferences,
    PregnancyStorageState pregnancyState,
  ) {
    final theme = Theme.of(context);

    final migrationCompleted = pregnancyState.legacyMigrationCompleted;

    final currentPregnancy = pregnancyState.currentPregnancy;

    // Use the new pregnancy architecture only
    // after migration has successfully completed.

    final effectivePreferences = migrationCompleted
        ? preferences.effectiveFor(currentPregnancy)
        : preferences;

    final hasName = profile.preferredName.trim().isNotEmpty ||
        profile.name.trim().isNotEmpty;

    final dataReady = !_isLoading && !_hasError && pregnancyState.isLoaded;

    final greeting = dataReady && hasName
        ? 'Welcome, ${profile.displayName}'
        : 'Welcome to SoundScope';

    // Determine whether an ongoing pregnancy
    // is available for automatic updates.

    final hasActivePregnancy = migrationCompleted
        ? currentPregnancy?.allowsPregnancyUpdates == true
        : profile.hasDueDate;

    final showPregnancyLanguage = dataReady &&
        hasActivePregnancy &&
        !effectivePreferences.pausePregnancyUpdates &&
        (effectivePreferences.displayPregnancyProgress ||
            effectivePreferences.displaySizeComparisons ||
            effectivePreferences.displayDevelopmentInformation);

    return RefreshIndicator(
      onRefresh: () => _loadData(
        forceReload: true,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          // ---------------------------------
          // Personalized greeting
          // ---------------------------------

          Text(
            greeting,
            style: theme.textTheme.headlineMedium,
          ),

          const SizedBox(height: 8),

          Text(
            showPregnancyLanguage
                ? 'Your pregnancy and wellness journey.'
                : 'Your wellness journey, at your own pace.',
            style: theme.textTheme.bodyLarge,
          ),

          const SizedBox(height: 24),

          // ---------------------------------
          // Pregnancy overview
          // ---------------------------------

          if (_isLoading)
            _buildLoadingCard()
          else if (_hasError || !pregnancyState.isLoaded)
            _buildErrorCard()
          else ...[
            PregnancyProgressCard(
              // Only one pregnancy data source
              // is provided at a time.

              profile: migrationCompleted ? null : profile,

              pregnancy: migrationCompleted ? currentPregnancy : null,

              // Pass the original saved preferences.
              // The card handles lifecycle status
              // independently.

              preferences: preferences,

              onOpenTracker: _openPregnancyTracker,

              onEditProfile: migrationCompleted ? null : _editProfile,

              onOpenPreferences: _openPreferences,

              onManagePregnancy:
                  migrationCompleted ? _openPregnancyManagement : null,
            ),

            // Provide access to pregnancy management
            // even when automatic updates are hidden.

            if (migrationCompleted &&
                (currentPregnancy == null ||
                    !hasActivePregnancy ||
                    effectivePreferences.pausePregnancyUpdates ||
                    (!effectivePreferences.displayPregnancyProgress &&
                        !effectivePreferences.displaySizeComparisons &&
                        !effectivePreferences
                            .displayDevelopmentInformation))) ...[
              const SizedBox(height: 12),
              _buildAction(
                context,
                icon: Icons.favorite_border,
                title: 'Pregnancy management',
                subtitle: 'Manage your pregnancy information '
                    'and history whenever you choose.',
                onTap: _openPregnancyManagement,
              ),
            ],
          ],

          const SizedBox(height: 24),

          // ---------------------------------
          // Quick actions
          // ---------------------------------

          Text(
            'Quick actions',
            style: theme.textTheme.titleLarge,
          ),

          const SizedBox(height: 12),

          _buildAction(
            context,
            icon: Icons.edit_note,
            title: 'Daily check-in',
            subtitle: 'Record your daily wellness information.',
            onTap: () => widget.onNavigate(1),
          ),

          _buildAction(
            context,
            icon: Icons.graphic_eq,
            title: 'Audio session',
            subtitle: 'Record audio or revisit your saved memories.',
            onTap: _openAudioMonitor,
          ),

          _buildAction(
            context,
            icon: Icons.insights,
            title: 'Your insights',
            subtitle: 'Review your wellness history.',
            onTap: () => widget.onNavigate(2),
          ),

          _buildAction(
            context,
            icon: Icons.chat_bubble_outline,
            title: 'Messages',
            subtitle: 'Open your messages.',
            onTap: () => widget.onNavigate(3),
          ),

          const SizedBox(height: 24),

          // ---------------------------------
          // Footer
          // ---------------------------------

          Center(
            child: Text(
              'Made for your journey.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------
  // Loading card
  // ---------------------------------------------

  Widget _buildLoadingCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Preparing your overview...',
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Loading error card
  // ---------------------------------------------

  Widget _buildErrorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline,
            ),
            const SizedBox(height: 12),
            Text(
              'Overview unavailable',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your saved information or preferences '
              'could not be loaded. Your other '
              'SoundScope features are still available.',
            ),
            const SizedBox(height: 16),
            OutlinedButton(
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

  // ---------------------------------------------
  // Reusable quick action card
  // ---------------------------------------------

  Widget _buildAction(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.chevron_right,
        ),
        onTap: onTap,
      ),
    );
  }
}
