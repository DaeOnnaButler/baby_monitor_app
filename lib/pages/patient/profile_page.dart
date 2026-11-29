import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/patient_profile.dart';
import '../../models/pregnancy_preferences.dart';
import '../../services/profile_storage_service.dart';
import '../../services/pregnancy_preferences_service.dart';
import '../../widgets/pregnancy_progress_card.dart';

import '../settings/pregnancy_preferences_page.dart';
import 'edit_profile_page.dart';
import 'pregnancy_tracker_page.dart';
import 'saved_recordings_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with WidgetsBindingObserver {
  final _storageService = ProfileStorageService();

  final _preferencesService = PregnancyPreferencesService();

  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadProfile();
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
  // Load profile and preferences
  // ---------------------------------------------

  Future<void> _loadProfile({
    bool forceReload = false,
  }) async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await _storageService.loadProfile(
        forceReload: forceReload,
      );

      await _preferencesService.loadPreferences(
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

  // ---------------------------------------------
  // Edit profile
  // ---------------------------------------------

  Future<void> _editProfile() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => EditProfilePage(
          profile: _storageService.currentProfile,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your profile has been updated.',
          ),
        ),
      );
    }
  }

  // ---------------------------------------------
  // Pregnancy preferences
  // ---------------------------------------------

  Future<void> _openPregnancyPreferences() async {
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
  // Pregnancy tracker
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
  // Saved audio memories
  // ---------------------------------------------

  void _openMemories() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SavedRecordingsPage(),
      ),
    );
  }

  // ---------------------------------------------
  // Clear local profile
  // ---------------------------------------------

  Future<void> _clearProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Clear profile information?',
        ),
        content: const Text(
          'This will remove the profile information '
          'saved on this device. Your audio memories '
          'and pregnancy preferences will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Clear profile'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await _storageService.clearProfile();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile information cleared.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to clear profile information.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------
  // Display helpers
  // ---------------------------------------------

  String _displayValue(String value) {
    return value.trim().isEmpty ? 'Not provided' : value;
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not provided';
    }

    return DateFormat('MMMM d, yyyy').format(date);
  }

  // ---------------------------------------------
  // Main interface
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: 'Edit profile',
            onPressed: _isLoading || _hasError ? null : _editProfile,
            icon: const Icon(Icons.edit_outlined),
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
                    valueListenable: _storageService.profileNotifier,
                    builder: (context, profile, child) {
                      return ValueListenableBuilder<PregnancyPreferences>(
                        valueListenable:
                            _preferencesService.preferencesNotifier,
                        builder: (context, preferences, child) {
                          return _buildProfile(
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
  // Profile content
  // ---------------------------------------------

  Widget _buildProfile(
    PatientProfile profile,
    PregnancyPreferences preferences,
  ) {
    final showPregnancyDetails = !preferences.pausePregnancyUpdates &&
        preferences.displayPregnancyProgress;

    return RefreshIndicator(
      onRefresh: () => _loadProfile(
        forceReload: true,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          _buildProfileHeader(profile),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit Profile'),
          ),
          const SizedBox(height: 24),
          PregnancyProgressCard(
            profile: profile,
            preferences: preferences,
            onOpenTracker: _openPregnancyTracker,
            onEditProfile: _editProfile,
            onOpenPreferences: _openPregnancyPreferences,
          ),
          if (showPregnancyDetails) ...[
            const SizedBox(height: 16),
            _buildPregnancyDetails(profile),
          ],
          const SizedBox(height: 20),
          _buildJourneyCard(profile, preferences),
          const SizedBox(height: 20),
          _buildPersonalCard(profile),
          const SizedBox(height: 20),
          _buildContactCard(profile),
          const SizedBox(height: 20),
          _buildHealthcareCard(profile),
          const SizedBox(height: 20),
          _buildSettingsCard(preferences),
          const SizedBox(height: 20),
          _buildPrivacyCard(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ---------------------------------------------
  // Profile header
  // ---------------------------------------------

  Widget _buildProfileHeader(
    PatientProfile profile,
  ) {
    final theme = Theme.of(context);

    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.person_outline,
            size: 48,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          profile.displayName,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          profile.hasProfileInformation
              ? 'Your SoundScope journey'
              : 'Complete your profile to get started',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Pregnancy details
  // ---------------------------------------------

  Widget _buildPregnancyDetails(
    PatientProfile profile,
  ) {
    return _buildInformationCard(
      title: 'Pregnancy details',
      children: [
        _buildInfoTile(
          icon: Icons.favorite_border,
          label: 'Baby nickname',
          value: _displayValue(
            profile.babyNickname,
          ),
        ),
        _buildInfoTile(
          icon: Icons.calendar_today_outlined,
          label: 'Estimated due date',
          value: _formatDate(profile.dueDate),
        ),
      ],
    );
  }

  // ---------------------------------------------
  // My Journey
  // ---------------------------------------------

  Widget _buildJourneyCard(
    PatientProfile profile,
    PregnancyPreferences preferences,
  ) {
    final showTracker = !preferences.pausePregnancyUpdates &&
        (preferences.displayPregnancyProgress ||
            preferences.displaySizeComparisons ||
            preferences.displayDevelopmentInformation);

    return _buildInformationCard(
      title: 'My Journey',
      children: [
        if (showTracker)
          _buildNavigationTile(
            icon: Icons.favorite_border,
            title: 'Pregnancy journey',
            subtitle: 'Explore your pregnancy information',
            onTap: _openPregnancyTracker,
          ),
        _buildNavigationTile(
          icon: Icons.graphic_eq,
          title: 'My Memories',
          subtitle: 'Revisit your saved audio recordings',
          onTap: _openMemories,
        ),
        _buildNavigationTile(
          icon: Icons.health_and_safety_outlined,
          title: 'My Insurance',
          subtitle: 'Planned for a future update',
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Personal information
  // ---------------------------------------------

  Widget _buildPersonalCard(
    PatientProfile profile,
  ) {
    return _buildInformationCard(
      title: 'Personal information',
      children: [
        _buildInfoTile(
          icon: Icons.person_outline,
          label: 'Full name',
          value: _displayValue(profile.name),
        ),
        _buildInfoTile(
          icon: Icons.badge_outlined,
          label: 'Preferred name',
          value: _displayValue(
            profile.preferredName,
          ),
        ),
        _buildInfoTile(
          icon: Icons.cake_outlined,
          label: 'Date of birth',
          value: _formatDate(profile.dateOfBirth),
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Contact information
  // ---------------------------------------------

  Widget _buildContactCard(
    PatientProfile profile,
  ) {
    return _buildInformationCard(
      title: 'Contact information',
      children: [
        _buildInfoTile(
          icon: Icons.email_outlined,
          label: 'Contact email',
          value: _displayValue(profile.email),
        ),
        _buildInfoTile(
          icon: Icons.phone_outlined,
          label: 'Phone number',
          value: _displayValue(profile.phone),
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Healthcare information
  // ---------------------------------------------

  Widget _buildHealthcareCard(
    PatientProfile profile,
  ) {
    return _buildInformationCard(
      title: 'My Healthcare',
      children: [
        _buildInfoTile(
          icon: Icons.local_hospital_outlined,
          label: 'Healthcare provider',
          value: _displayValue(
            profile.healthcareProvider,
          ),
        ),
        _buildNavigationTile(
          icon: Icons.location_on_outlined,
          title: 'Care Finder',
          subtitle: 'Planned for a future update',
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Settings
  // ---------------------------------------------

  Widget _buildSettingsCard(
    PregnancyPreferences preferences,
  ) {
    return _buildInformationCard(
      title: 'Settings',
      children: [
        _buildNavigationTile(
          icon: Icons.tune,
          title: 'Pregnancy preferences',
          subtitle: preferences.pausePregnancyUpdates
              ? 'Pregnancy updates are paused'
              : 'Customize your pregnancy updates',
          onTap: _openPregnancyPreferences,
        ),
        _buildNavigationTile(
          icon: Icons.palette_outlined,
          title: 'Appearance',
          subtitle: 'Themes, colors and accessibility',
        ),
        _buildNavigationTile(
          icon: Icons.notifications_outlined,
          title: 'Notifications',
          subtitle: 'Planned for a future update',
        ),
        _buildNavigationTile(
          icon: Icons.lock_outline,
          title: 'Privacy and security',
          subtitle: 'Secure accounts are not implemented yet',
        ),
        _buildNavigationTile(
          icon: Icons.science_outlined,
          title: 'Research participation',
          subtitle: 'Consent and monitoring preferences — planned',
        ),
        _buildNavigationTile(
          icon: Icons.flight_outlined,
          title: 'Travel Mode',
          subtitle: 'Healthcare access while traveling — planned',
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text(
            'Clear local profile',
          ),
          subtitle: const Text(
            'Remove saved profile information',
          ),
          onTap: _clearProfile,
        ),
      ],
    );
  }

  // ---------------------------------------------
  // Privacy information
  // ---------------------------------------------

  Widget _buildPrivacyCard() {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Development prototype: profile '
                'information and pregnancy preferences '
                'are stored locally. Secure accounts '
                'and research data protection are not '
                'implemented yet. Use fictional '
                'information only.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Reusable information card
  // ---------------------------------------------

  Widget _buildInformationCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Information tile
  // ---------------------------------------------

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(label),
      subtitle: Text(value),
    );
  }

  // ---------------------------------------------
  // Navigation tile
  // ---------------------------------------------

  Widget _buildNavigationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    final enabled = onTap != null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: enabled,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: enabled ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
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
              'Unable to load your profile or preferences.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _loadProfile(
                forceReload: true,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
