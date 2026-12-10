import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';

import '../../core/audio/audio_inspection_exceptions.dart';
import '../../models/audio/waveform_data.dart';
import '../../services/audio/waveform_worker.dart';

import 'audio_waveform_widget.dart';

/// Loads and displays a measured waveform for a
/// finalized audio recording.
class AudioWaveformPreview extends StatefulWidget {
  final String filePath;
  final double? playbackProgress;

  const AudioWaveformPreview({
    super.key,
    required this.filePath,
    this.playbackProgress,
  });

  @override
  State<AudioWaveformPreview> createState() => _AudioWaveformPreviewState();
}

class _AudioWaveformPreviewState extends State<AudioWaveformPreview> {
  WaveformData? _waveform;

  bool _isLoading = true;
  bool _showRms = false;

  String? _message;

  int _channelIndex = 0;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadWaveform();
  }

  @override
  void didUpdateWidget(
    covariant AudioWaveformPreview oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.filePath != widget.filePath) {
      _channelIndex = 0;
      _loadWaveform();
    }
  }

  Future<void> _loadWaveform() async {
    final requestId = ++_requestId;

    final path = widget.filePath;
    final channel = _channelIndex;

    setState(() {
      _isLoading = true;
      _message = null;
      _waveform = null;
    });

    try {
      final waveform = await compute(
        generateWaveformInBackground,
        <String, Object>{
          'filePath': path,
          'channelIndex': channel,
        },
        debugLabel: 'SoundScope waveform generation',
      );

      if (!mounted || requestId != _requestId) {
        return;
      }

      setState(() {
        _waveform = waveform;
        _isLoading = false;
      });
    } on UnsupportedAudioFormatException catch (e, stack) {
      debugPrint('Waveform unsupported format: $e');
      debugPrintStack(stackTrace: stack);
      _finishWithMessage(
        requestId,
        'Measured waveforms are not yet available '
        'for this audio format.',
      );
    } on InvalidAudioStructureException catch (e, stack) {
      debugPrint('Waveform invalid audio structure: $e');
      debugPrintStack(stackTrace: stack);
      _finishWithMessage(
        requestId,
        'A measured waveform could not be generated. '
        'The recording may use an unsupported format '
        'or contain invalid audio data.',
      );
    } catch (e, stack) {
      debugPrint('Waveform generation failed: $e');
      debugPrintStack(stackTrace: stack);
      _finishWithMessage(
        requestId,
        'Unable to generate the measured waveform.',
      );
    }
  }

  void _finishWithMessage(
    int requestId,
    String message,
  ) {
    if (!mounted || requestId != _requestId) {
      return;
    }

    setState(() {
      _isLoading = false;
      _message = message;
    });
  }

  @override
  void dispose() {
    _requestId++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 150,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Generating measured waveform...'),
            ],
          ),
        ),
      );
    }

    final waveform = _waveform;

    if (waveform == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
        ),
        child: Column(
          children: [
            const Icon(Icons.audio_file_outlined),
            const SizedBox(height: 8),
            Text(
              _message ?? 'Waveform unavailable.',
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _loadWaveform,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (waveform.numChannels > 1) ...[
          DropdownButton<int>(
            value: _channelIndex,
            isExpanded: true,
            items: List.generate(
              waveform.numChannels,
              (index) => DropdownMenuItem(
                value: index,
                child: Text('Channel ${index + 1}'),
              ),
            ),
            onChanged: (value) {
              if (value == null || value == _channelIndex) {
                return;
              }

              _channelIndex = value;
              _loadWaveform();
            },
          ),
          const SizedBox(height: 8),
        ],
        AudioWaveformWidget(
          waveform: waveform,
          playbackProgress: widget.playbackProgress,
          showRms: _showRms,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show RMS amplitude'),
          subtitle: const Text(
            'Root mean square signal amplitude',
          ),
          value: _showRms,
          onChanged: (value) {
            setState(() {
              _showRms = value;
            });
          },
        ),
        Text(
          'Normalized digital amplitudes. '
          'Not a measurement of fetal health.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
