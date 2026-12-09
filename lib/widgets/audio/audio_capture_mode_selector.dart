import 'package:flutter/material.dart';

import '../../models/audio/audio_capture_config.dart';

class AudioCaptureModeSelector extends StatelessWidget {
  final AudioCaptureMode selectedMode;
  final ValueChanged<AudioCaptureMode> onChanged;
  final bool enabled;

  const AudioCaptureModeSelector({
    super.key,
    required this.selectedMode,
    required this.onChanged,
    this.enabled = true,
  });

  AudioCaptureConfig get _selectedConfig =>
      selectedMode == AudioCaptureMode.research
          ? AudioCaptureConfig.research
          : AudioCaptureConfig.standard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final config = _selectedConfig;

    final estimatedBytes = config.estimateFileSize(
      const Duration(minutes: 1),
    );

    final estimatedStorage = estimatedBytes == null
        ? 'Unknown'
        : '${(estimatedBytes / 1000000).toStringAsFixed(2)} MB/min';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recording quality',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Choose how your audio will be recorded.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _buildModeOption(
              context,
              mode: AudioCaptureMode.standard,
              title: 'Standard recording',
              description: 'AAC audio with smaller file sizes.',
              icon: Icons.mic_outlined,
            ),
            const SizedBox(height: 8),
            _buildModeOption(
              context,
              mode: AudioCaptureMode.research,
              title: 'Research-quality recording',
              description: 'Uncompressed WAV audio for detailed analysis.',
              icon: Icons.graphic_eq,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            _buildDetail(
              context,
              'Requested sample rate',
              '${config.sampleRate} Hz',
            ),
            _buildDetail(
              context,
              'Requested channels',
              config.numChannels == 1 ? 'Mono' : '${config.numChannels}',
            ),
            _buildDetail(
              context,
              'Requested format',
              config.isResearchMode ? '16-bit PCM WAV' : 'AAC / M4A',
            ),
            _buildDetail(
              context,
              'Estimated storage',
              estimatedStorage,
            ),
            if (config.isResearchMode) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Uncompressed audio supports experimental '
                  'signal analysis. Actual recording properties '
                  'depend on your device. Selecting this mode '
                  'does not enroll you in a research study.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
            if (!enabled) ...[
              const SizedBox(height: 12),
              Text(
                'Finish your current audio activity '
                'before changing recording quality.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildModeOption(
    BuildContext context, {
    required AudioCaptureMode mode,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = selectedMode == mode;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? () => onChanged(mode) : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: enabled ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: enabled && selected
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetail(
    BuildContext context,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
