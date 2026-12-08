import 'package:flutter/material.dart';

import '../models/patient_profile.dart';
import '../models/pregnancy_profile.dart';
import '../models/pregnancy_preferences.dart';
import '../models/pregnancy_status.dart';
import '../services/pregnancy_service.dart';

class PregnancyProgressCard extends StatelessWidget {
  // Legacy profile support during migration.
  final PatientProfile? profile;

  // New pregnancy architecture.
  final PregnancyProfile? pregnancy;

  final PregnancyPreferences preferences;

  final VoidCallback? onOpenTracker;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenPreferences;
  final VoidCallback? onManagePregnancy;

  const PregnancyProgressCard({
    super.key,
    this.profile,
    this.pregnancy,
    required this.preferences,
    this.onOpenTracker,
    this.onEditProfile,
    this.onOpenPreferences,
    this.onManagePregnancy,
  }) : assert(profile == null || pregnancy == null);

  // ---------------------------------------------
  // Resolve pregnancy information
  // ---------------------------------------------

  Object? get _pregnancySource => pregnancy ?? profile;

  bool get _hasDueDate => pregnancy?.hasDueDate ?? profile?.hasDueDate ?? false;

  PregnancyPreferences get _effectivePreferences =>
      preferences.effectiveFor(pregnancy);

  // ---------------------------------------------
  // Main card
  // ---------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (preferences.pausePregnancyUpdates) {
      return _buildPausedCard(context);
    }

    if (pregnancy?.status == PregnancyStatus.paused) {
      return _buildLifecyclePausedCard(context);
    }

    if (pregnancy?.isHistorical == true) {
      return _buildNoPregnancyCard(context);
    }

    if (_pregnancySource == null) {
      return _buildNoPregnancyCard(context);
    }

    final effectivePreferences = _effectivePreferences;

    if (!effectivePreferences.displayPregnancyProgress &&
        !effectivePreferences.displaySizeComparisons &&
        !effectivePreferences.displayDevelopmentInformation) {
      return _buildHiddenCard(context);
    }

    if (!_hasDueDate) {
      return _buildMissingDueDateCard(context);
    }

    if (!PregnancyService.hasValidPregnancyEstimate(
      _pregnancySource,
    )) {
      return _buildUnavailableCard(context);
    }

    return _buildProgressCard(
      context,
      effectivePreferences,
    );
  }

  // ---------------------------------------------
  // Main pregnancy progress card
  // ---------------------------------------------

  Widget _buildProgressCard(
    BuildContext context,
    PregnancyPreferences effectivePreferences,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final currentDate = DateTime.now();

    final week = PregnancyService.currentWeekInformation(
      _pregnancySource,
      currentDate: currentDate,
    );

    final progress = PregnancyService.progress(
      _pregnancySource,
      currentDate: currentDate,
    );

    final trimester = PregnancyService.trimester(
      _pregnancySource,
      currentDate: currentDate,
    );

    final showProgress = effectivePreferences.displayPregnancyProgress;

    final showComparison = effectivePreferences.displaySizeComparisons &&
        week != null &&
        week.week >= 4 &&
        week.week <= 40 &&
        week.sizeComparison != 'Not available';

    final showDevelopment = effectivePreferences.displayDevelopmentInformation;

    final isMultiplePregnancy = pregnancy?.isMultiplePregnancy ?? false;

    final babyName = PregnancyService.babyDisplayName(
      _pregnancySource,
    );

    return Card(
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------------------------------
            // Card header
            // ---------------------------------

            Row(
              children: [
                Icon(
                  Icons.favorite_border,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    pregnancy?.displayName ?? 'My Pregnancy Journey',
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

            // ---------------------------------
            // Pregnancy progress
            // ---------------------------------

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
                  _pregnancySource,
                  currentDate: currentDate,
                ),
                style: theme.textTheme.headlineMedium,
              ),
            ],

            // ---------------------------------
            // Weekly educational size comparison
            // ---------------------------------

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
                      babyName,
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
                      isMultiplePregnancy
                          ? 'This is a general educational '
                              'comparison for this stage of '
                              'pregnancy, not a measurement '
                              'of either or any individual '
                              'baby. Each baby may grow '
                              'differently.'
                          : 'Just a little comparison, '
                              'not a measurement. Every '
                              'baby grows and develops '
                              'at their own pace.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],

            // ---------------------------------
            // Comparison unavailable
            // ---------------------------------

            if (effectivePreferences.displaySizeComparisons &&
                !showComparison) ...[
              const SizedBox(height: 16),
              const Text(
                'A weekly size comparison is not '
                'available for this stage.',
              ),
            ],

            // ---------------------------------
            // Progress bar and countdown
            // ---------------------------------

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
                  _pregnancySource,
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

            // ---------------------------------
            // Development-only display mode
            // ---------------------------------

            if (showDevelopment && !showProgress && !showComparison) ...[
              const SizedBox(height: 16),
              const Text(
                'Explore general pregnancy development '
                'and wellness information at your own pace.',
              ),
            ],

            // ---------------------------------
            // Educational disclaimer
            // ---------------------------------

            const SizedBox(height: 16),

            Text(
              'Pregnancy estimates and comparisons '
              'are educational and are not a measure '
              'of fetal health or development.',
              style: theme.textTheme.bodySmall,
            ),

            // ---------------------------------
            // Open pregnancy tracker
            // ---------------------------------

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

            // ---------------------------------
            // Open pregnancy management
            // ---------------------------------

            if (onManagePregnancy != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onManagePregnancy,
                  icon: const Icon(
                    Icons.settings_outlined,
                  ),
                  label: const Text(
                    'Manage pregnancy',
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
  // Global pregnancy updates paused
  // ---------------------------------------------

  Widget _buildPausedCard(BuildContext context) {
    return _buildMessageCard(
      context,
      icon: Icons.pause_circle_outline,
      title: 'Your space, your pace',
      message: 'Pregnancy updates are currently paused '
          'in your preferences. You can change '
          'these settings whenever you feel ready.',
      buttonLabel: 'Manage preferences',
      onPressed: onOpenPreferences,
    );
  }

  // ---------------------------------------------
  // Individual pregnancy lifecycle paused
  // ---------------------------------------------

  Widget _buildLifecyclePausedCard(
    BuildContext context,
  ) {
    return _buildMessageCard(
      context,
      icon: Icons.pause_circle_outline,
      title: 'Your space, your pace',
      message: 'Updates for your current pregnancy '
          'are paused. Your pregnancy information '
          'and existing memories are preserved. '
          'You can resume whenever you feel ready.',
      buttonLabel: 'Manage pregnancy',
      onPressed: onManagePregnancy,
    );
  }

  // ---------------------------------------------
  // No current pregnancy
  // ---------------------------------------------

  Widget _buildNoPregnancyCard(
    BuildContext context,
  ) {
    return _buildMessageCard(
      context,
      icon: Icons.favorite_border,
      title: 'Your wellness journey',
      message: 'SoundScope is here for your journey, '
          'at your own pace. You can manage your '
          'pregnancy information whenever you '
          'feel ready.',
      buttonLabel: 'Manage pregnancy',
      onPressed: onManagePregnancy,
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
      message: 'Your pregnancy overview is hidden '
          'based on your current preferences.',
      buttonLabel: 'Manage preferences',
      onPressed: onOpenPreferences,
    );
  }

  // ---------------------------------------------
  // Missing estimated due date
  // ---------------------------------------------

  Widget _buildMissingDueDateCard(
    BuildContext context,
  ) {
    return _buildMessageCard(
      context,
      icon: Icons.calendar_month_outlined,
      title: 'Personalize your journey',
      message: 'If you would like to see pregnancy '
          'updates, you can add the estimated '
          'due date provided by your healthcare '
          'professional.',
      buttonLabel:
          onManagePregnancy != null ? 'Manage pregnancy' : 'Update profile',
      onPressed: onManagePregnancy ?? onEditProfile,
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
      message: 'A current pregnancy estimate cannot '
          'be displayed using your saved due date. '
          'You can review your pregnancy information '
          'or change your display preferences.',
      buttonLabel:
          onManagePregnancy != null ? 'Manage pregnancy' : 'Review profile',
      onPressed: onManagePregnancy ?? onEditProfile,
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
