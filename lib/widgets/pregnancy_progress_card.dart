import 'package:flutter/material.dart';

import '../models/patient_profile.dart';
import '../models/pregnancy_preferences.dart';
import '../services/pregnancy_service.dart';

class PregnancyProgressCard extends StatelessWidget {
  final PatientProfile profile;
  final PregnancyPreferences preferences;
  final VoidCallback? onOpenTracker;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenPreferences;

  const PregnancyProgressCard({
    super.key,
    required this.profile,
    required this.preferences,
    this.onOpenTracker,
    this.onEditProfile,
    this.onOpenPreferences,
  });

  @override
  Widget build(BuildContext context) {
    if (preferences.pausePregnancyUpdates) {
      return _buildPausedCard(context);
    }

    if (!preferences.displayPregnancyProgress &&
        !preferences.displaySizeComparisons) {
      return _buildHiddenCard(context);
    }

    if (!profile.hasDueDate) {
      return _buildMissingDueDateCard(context);
    }

    if (!PregnancyService.hasValidPregnancyEstimate(profile)) {
      return _buildUnavailableCard(context);
    }

    return _buildProgressCard(context);
  }

  // ---------------------------------------------
  // Main pregnancy progress card
  // ---------------------------------------------

  Widget _buildProgressCard(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final currentDate = DateTime.now();

    final week = PregnancyService.currentWeekInformation(
      profile,
      currentDate: currentDate,
    );

    final progress = PregnancyService.progress(
      profile,
      currentDate: currentDate,
    );

    final trimester = PregnancyService.trimester(
      profile,
      currentDate: currentDate,
    );

    final showProgress = preferences.displayPregnancyProgress;

    final showComparison = preferences.displaySizeComparisons &&
        week != null &&
        week.week >= 4 &&
        week.week <= 40 &&
        week.sizeComparison != 'Not available';

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.favorite_border,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'My Pregnancy Journey',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (onOpenPreferences != null)
                  IconButton(
                    tooltip: 'Pregnancy preferences',
                    onPressed: onOpenPreferences,
                    icon: const Icon(Icons.tune),
                  ),
              ],
            ),
            if (showProgress) ...[
              const SizedBox(height: 16),
              Text(
                PregnancyService.trimesterLabel(
                  trimester,
                ),
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(
                PregnancyService.gestationalAgeLabel(
                  profile,
                  currentDate: currentDate,
                ),
                style: theme.textTheme.headlineMedium,
              ),
            ],
            if (showComparison) ...[
              const SizedBox(height: 24),
              Center(
                child: Column(
                  children: [
                    Text(
                      week.illustration,
                      style: const TextStyle(
                        fontSize: 72,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      profile.babyNickname.trim().isEmpty
                          ? 'Your little one'
                          : profile.babyDisplayName,
                      style: theme.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Approximate size comparison: '
                      '${week.sizeComparison}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Just a little comparison, not a '
                      'measurement. Every baby grows and '
                      'develops at their own pace.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
            if (showProgress) ...[
              const SizedBox(height: 24),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: colors.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                PregnancyService.countdownLabel(
                  profile,
                  currentDate: currentDate,
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Based on your estimated due date.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (onOpenTracker != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenTracker,
                  icon: const Icon(
                    Icons.calendar_month_outlined,
                  ),
                  label: const Text(
                    'Explore my pregnancy journey',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------
  // Pregnancy updates paused
  // ---------------------------------------------

  Widget _buildPausedCard(BuildContext context) {
    return _buildMessageCard(
      context,
      icon: Icons.pause_circle_outline,
      title: 'Your space, your pace',
      message: 'Pregnancy updates are currently paused. '
          'You can change your preferences whenever '
          'you feel ready.',
      buttonLabel: 'Manage preferences',
      onPressed: onOpenPreferences,
    );
  }

  // ---------------------------------------------
  // Pregnancy overview hidden
  // ---------------------------------------------

  Widget _buildHiddenCard(BuildContext context) {
    return _buildMessageCard(
      context,
      icon: Icons.favorite_border,
      title: 'Your wellness journey',
      message: 'Your pregnancy overview is hidden based '
          'on your current preferences.',
      buttonLabel: 'Manage preferences',
      onPressed: onOpenPreferences,
    );
  }

  // ---------------------------------------------
  // No estimated due date
  // ---------------------------------------------

  Widget _buildMissingDueDateCard(
    BuildContext context,
  ) {
    return _buildMessageCard(
      context,
      icon: Icons.calendar_month_outlined,
      title: 'Personalize your journey',
      message: 'If you would like to see pregnancy updates, '
          'you can add your estimated due date '
          'to your profile.',
      buttonLabel: 'Update profile',
      onPressed: onEditProfile,
    );
  }

  // ---------------------------------------------
  // Pregnancy estimate unavailable
  // ---------------------------------------------

  Widget _buildUnavailableCard(
    BuildContext context,
  ) {
    return _buildMessageCard(
      context,
      icon: Icons.info_outline,
      title: 'Pregnancy overview unavailable',
      message: 'A current pregnancy estimate cannot be '
          'displayed using your saved due date. '
          'You can review your profile or change '
          'your pregnancy preferences.',
      buttonLabel: 'Review profile',
      onPressed: onEditProfile,
    );
  }

  // ---------------------------------------------
  // Reusable message card
  // ---------------------------------------------

  Widget _buildMessageCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String buttonLabel,
    VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: colors.primary,
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(message),
            if (onPressed != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onPressed,
                child: Text(buttonLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
