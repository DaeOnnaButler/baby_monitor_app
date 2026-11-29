import 'package:flutter/material.dart';

import '../../models/patient_profile.dart';
import '../../models/pregnancy_preferences.dart';
import '../../services/profile_storage_service.dart';
import '../../services/pregnancy_preferences_service.dart';
import '../../widgets/pregnancy_progress_card.dart';

import '../settings/pregnancy_preferences_page.dart';
import 'audio_monitor_page.dart';
import 'edit_profile_page.dart';
import 'pregnancy_tracker_page.dart';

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

  bool _isLoading = true;
  bool _hasError = false;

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

  // Refresh date-based calculations when the app resumes.

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------
  // Load saved profile and preferences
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
                return _buildHome(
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
  // Home page content
  // ---------------------------------------------

  Widget _buildHome(
    PatientProfile profile,
    PregnancyPreferences preferences,
  ) {
    final theme = Theme.of(context);

    final hasName = profile.preferredName.trim().isNotEmpty ||
        profile.name.trim().isNotEmpty;

    final greeting = !_isLoading && !_hasError && hasName
        ? 'Welcome, ${profile.displayName}'
        : 'Welcome to SoundScope';

    final showPregnancyLanguage = !_isLoading &&
        !_hasError &&
        !preferences.pausePregnancyUpdates &&
        (preferences.displayPregnancyProgress ||
            preferences.displaySizeComparisons ||
            preferences.displayDevelopmentInformation);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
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
        if (_isLoading)
          _buildLoadingCard()
        else if (_hasError)
          _buildErrorCard()
        else ...[
          PregnancyProgressCard(
            profile: profile,
            preferences: preferences,
            onOpenTracker: _openPregnancyTracker,
            onEditProfile: _editProfile,
            onOpenPreferences: _openPreferences,
          ),
          if (!preferences.pausePregnancyUpdates &&
              preferences.displayDevelopmentInformation &&
              !preferences.displayPregnancyProgress &&
              !preferences.displaySizeComparisons &&
              profile.hasDueDate) ...[
            const SizedBox(height: 12),
            _buildAction(
              context,
              icon: Icons.menu_book_outlined,
              title: 'Pregnancy information',
              subtitle: 'Explore general educational information.',
              onTap: _openPregnancyTracker,
            ),
          ],
        ],
        const SizedBox(height: 24),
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
            Text('Preparing your overview...'),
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
            const Icon(Icons.error_outline),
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
              onPressed: _loadData,
              child: const Text('Try again'),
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
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
