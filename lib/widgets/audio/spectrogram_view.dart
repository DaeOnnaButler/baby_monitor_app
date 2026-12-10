import 'package:flutter/material.dart';

import '../../models/audio/audio_window_type.dart';
import '../../models/audio/spectrogram_data.dart';
import '../../models/audio/spectrogram_palette.dart';
import 'spectrogram_heatmap.dart';

class SpectrogramView extends StatefulWidget {
  final SpectrogramData data;
  final double? playbackProgress;

  const SpectrogramView({
    super.key,
    required this.data,
    this.playbackProgress,
  });

  @override
  State<SpectrogramView> createState() => _SpectrogramViewState();
}

class _SpectrogramViewState extends State<SpectrogramView> {
  SpectrogramPalette _palette = SpectrogramPalette.inferno;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final config = data.config.stftConfig;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Spectrogram',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Measured spectral amplitude over time.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<SpectrogramPalette>(
          initialValue: _palette,
          decoration: const InputDecoration(
            labelText: 'Color palette',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          items: SpectrogramPalette.values
              .map(
                (palette) => DropdownMenuItem(
                  value: palette,
                  child: Text(palette.label),
                ),
              )
              .toList(),
          onChanged: (palette) {
            if (palette == null) return;

            setState(() {
              _palette = palette;
            });
          },
        ),
        const SizedBox(height: 16),
        SpectrogramHeatmap(
          data: data,
          palette: _palette,
          playbackProgress: widget.playbackProgress,
        ),
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text(
            'Spectrogram information',
          ),
          children: [
            _informationRow(
              'Sample rate',
              '${data.sampleRate} Hz',
            ),
            _informationRow(
              'Audio channel',
              '${data.channelIndex + 1} '
                  'of ${data.numChannels}',
            ),
            _informationRow(
              'Duration',
              '${data.durationSeconds.toStringAsFixed(2)} s',
            ),
            _informationRow(
              'FFT size',
              '${config.fftSize} samples',
            ),
            _informationRow(
              'Window',
              config.windowType.label,
            ),
            _informationRow(
              'Window convention',
              config.windowConvention.name,
            ),
            _informationRow(
              'Overlap',
              '${config.overlapPercentage.toStringAsFixed(1)}%',
            ),
            _informationRow(
              'FFT bin spacing',
              '${data.fftFrequencyResolution.toStringAsFixed(2)} Hz',
            ),
            _informationRow(
              'Original STFT frames',
              '${data.originalStftFrameCount}',
            ),
            _informationRow(
              'Display dimensions',
              '${data.timeBinCount} × '
                  '${data.frequencyBinCount}',
            ),
            _informationRow(
              'Aggregation',
              'Maximum spectral amplitude',
            ),
            _informationRow(
              'Display range',
              '${data.config.minimumDb} to '
                  '${data.config.maximumDb} dBFS',
            ),
          ],
        ),
        if (data.isTimeAggregated)
          Padding(
            padding: const EdgeInsets.only(
              bottom: 8,
            ),
            child: Text(
              'Time bins have been aggregated '
              'for display. The original recording '
              'remains unchanged.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        Text(
          'Experimental acoustic analysis. '
          'Spectral patterns do not identify fetal '
          'movement or establish fetal well-being.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _informationRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 5,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
