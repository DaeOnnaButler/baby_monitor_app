import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/patient_profile.dart';
import '../../services/profile_storage_service.dart';
import '../../core/utils/pregnancy_calculator.dart';

import 'edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _storageService = ProfileStorageService();

  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();

    _loadProfile();
  }

  // ---------------------------------------------
  // Load saved profile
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
  // Open Edit Profile page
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
  // Clear prototype profile
  // ---------------------------------------------

  Future<void> _clearProfile() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear profile information?'),
        content: const Text(
          'This will remove the profile information '
          'saved on this device. Your audio memories '
          'will not be deleted.',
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
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _hasError
              ? _buildErrorState()
              : ValueListenableBuilder<PatientProfile>(
                  valueListenable: _storageService.profileNotifier,
                  builder: (context, profile, child) {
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
                            icon: const Icon(
                              Icons.edit_outlined,
                            ),
                            label: const Text(
                              'Edit Profile',
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildPregnancyCard(profile),
                          const SizedBox(height: 20),
                          _buildPersonalCard(profile),
                          const SizedBox(height: 20),
                          _buildContactCard(profile),
                          const SizedBox(height: 20),
                          _buildSettingsCard(),
                          const SizedBox(height: 20),
                          _buildPrivacyCard(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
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
  // Pregnancy information
  // ---------------------------------------------

  Widget _buildPregnancyCard(
    PatientProfile profile,
  ) {
    final theme = Theme.of(context);
    final dueDate = profile.dueDate;

    final gestationalDays = dueDate == null
        ? null
        : PregnancyCalculator.gestationalAgeInDays(
            dueDate,
          );

    final showPregnancyEstimate = gestationalDays != null &&
        gestationalDays >= 0 &&
        gestationalDays <= 294;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My pregnancy',
              style: theme.textTheme.titleLarge,
            ),
            const Divider(height: 24),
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
              value: _formatDate(dueDate),
            ),
            if (dueDate != null && showPregnancyEstimate) ...[
              const SizedBox(height: 16),
              Text(
                PregnancyCalculator.formattedGestationalAge(dueDate),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Estimated trimester '
                '${PregnancyCalculator.trimester(dueDate)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LinearProgressIndicator(
                  value: PregnancyCalculator.pregnancyProgress(dueDate),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 10),
              _buildCountdown(dueDate),
              const SizedBox(height: 12),
              Text(
                'Estimates are based on the entered '
                'due date, not a medical assessment.',
                style: theme.textTheme.bodySmall,
              ),
            ] else if (dueDate != null) ...[
              const SizedBox(height: 12),
              const Text(
                'A current pregnancy estimate is not '
                'available for this due date. You can '
                'review or update it in Edit Profile.',
              ),
            ] else ...[
              const SizedBox(height: 12),
              const Text(
                'Add an estimated due date to view '
                'your pregnancy progress.',
              ),
            ],
            const Divider(height: 28),
            _buildInfoTile(
              icon: Icons.local_hospital_outlined,
              label: 'Healthcare provider',
              value: _displayValue(
                profile.healthcareProvider,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountdown(DateTime dueDate) {
    final days = PregnancyCalculator.daysUntilDueDate(dueDate);

    String message;

    if (days > 0) {
      message = '$days days until estimated due date';
    } else if (days == 0) {
      message = 'Estimated due date is today';
    } else {
      message = '${days.abs()} days past estimated due date';
    }

    return Text(message);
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
  // Basic settings
  // ---------------------------------------------

  Widget _buildSettingsCard() {
    return _buildInformationCard(
      title: 'Settings',
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.palette_outlined,
          ),
          title: const Text('Appearance'),
          subtitle: const Text(
            'Planned for a future update',
          ),
          enabled: false,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.notifications_outlined,
          ),
          title: const Text('Notifications'),
          subtitle: const Text(
            'Planned for a future update',
          ),
          enabled: false,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.lock_outline,
          ),
          title: const Text('Account and security'),
          subtitle: const Text(
            'Authentication is not implemented yet',
          ),
          enabled: false,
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
                'information is stored locally. '
                'Secure accounts and research data '
                'protection are not implemented yet. '
                'Use fictional information only.',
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
  // Reusable information tile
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
  // Error state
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
              'Unable to load your profile.',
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
