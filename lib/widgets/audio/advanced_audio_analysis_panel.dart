import 'package:flutter/material.dart';

import '../../controllers/audio/spectral_processing_controller.dart';
import '../../models/audio/spectrogram_config.dart';
import 'spectrogram_view.dart';

class AdvancedAudioAnalysisPanel extends StatefulWidget {
  final String filePath;
  final double? playbackProgress;

  const AdvancedAudioAnalysisPanel({
    super.key,
    required this.filePath,
    this.playbackProgress,
  });

  @override
  State<AdvancedAudioAnalysisPanel> createState() =>
      _AdvancedAudioAnalysisPanelState();
}

class _AdvancedAudioAnalysisPanelState
    extends State<AdvancedAudioAnalysisPanel> {
  final _controller = SpectralProcessingController();

  bool _expanded = false;

  double _maximumFrequency = 2000;

  Future<void> _generateSpectrogram() async {
    await _controller.analyze(
      filePath: widget.filePath,
      config: SpectrogramConfig(
        maximumFrequencyHz: _maximumFrequency,
      ),
    );
  }

  @override
  void didUpdateWidget(
    covariant AdvancedAudioAnalysisPanel oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.filePath != widget.filePath) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: ExpansionTile(
        leading: const Icon(Icons.analytics_outlined),
        title: const Text('Advanced Audio Analysis'),
        subtitle: const Text(
          'Experimental research tools',
        ),
        onExpansionChanged: (expanded) {
          setState(() {
            _expanded = expanded;
          });

          if (!expanded) {
            _controller.reset();
          }
        },
        children: [
          if (_expanded)
            Padding(
              padding: const EdgeInsets.all(16),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final state = _controller.state;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Time-frequency analysis',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Examine the frequency content '
                        'of the original recording. '
                        'Analysis does not modify the audio.',
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<double>(
                        initialValue: _maximumFrequency,
                        decoration: const InputDecoration(
                          labelText: 'Maximum frequency',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 250.0,
                            child: Text('250 Hz'),
                          ),
                          DropdownMenuItem(
                            value: 500.0,
                            child: Text('500 Hz'),
                          ),
                          DropdownMenuItem(
                            value: 1000.0,
                            child: Text('1,000 Hz'),
                          ),
                          DropdownMenuItem(
                            value: 2000.0,
                            child: Text('2,000 Hz'),
                          ),
                          DropdownMenuItem(
                            value: 4000.0,
                            child: Text('4,000 Hz'),
                          ),
                        ],
                        onChanged: state.isBusy
                            ? null
                            : (value) {
                                if (value == null) return;

                                _controller.reset();

                                setState(() {
                                  _maximumFrequency = value;
                                });
                              },
                      ),
                      const SizedBox(height: 16),
                      if (state.isBusy) ...[
                        const LinearProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(state.status.name == 'preparing'
                            ? 'Preparing audio analysis...'
                            : 'Generating spectrogram...'),
                        TextButton(
                          onPressed: _controller.cancel,
                          child: const Text('Cancel analysis'),
                        ),
                      ] else ...[
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _generateSpectrogram,
                            icon: const Icon(Icons.analytics),
                            label: Text(
                              state.hasData
                                  ? 'Regenerate spectrogram'
                                  : 'Generate spectrogram',
                            ),
                          ),
                        ),
                      ],
                      if (state.message != null) ...[
                        const SizedBox(height: 12),
                        Text(state.message!),
                      ],
                      if (state.hasData) ...[
                        const SizedBox(height: 20),
                        SpectrogramView(
                          data: state.data!,
                          playbackProgress: widget.playbackProgress,
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        'Currently supports compatible PCM '
                        'WAV recordings. This experimental '
                        'analysis does not identify fetal '
                        'movement or assess fetal health.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
