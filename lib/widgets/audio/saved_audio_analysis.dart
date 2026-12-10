import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/audio_recording.dart';
import '../../services/recording_storage_service.dart';
import 'audio_metadata_panel.dart';
import 'audio_waveform_preview.dart';

class SavedAudioAnalysis extends StatefulWidget {
  final AudioRecording recording;
  final RecordingStorageService storageService;
  final Stream<Duration> positionStream;
  final Duration? playbackDuration;
  final bool isPlaying;

  const SavedAudioAnalysis({
    super.key,
    required this.recording,
    required this.storageService,
    required this.positionStream,
    required this.isPlaying,
    this.playbackDuration,
  });

  @override
  State<SavedAudioAnalysis> createState() => _SavedAudioAnalysisState();
}

class _SavedAudioAnalysisState extends State<SavedAudioAnalysis> {
  late Future<String> _pathFuture;

  @override
  void initState() {
    super.initState();
    _pathFuture = _resolvePath();
  }

  @override
  void didUpdateWidget(
    covariant SavedAudioAnalysis oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.recording.id != widget.recording.id ||
        oldWidget.recording.fileName != widget.recording.fileName) {
      _pathFuture = _resolvePath();
    }
  }

  Future<String> _resolvePath() async {
    final path = await widget.storageService.getRecordingPath(
      widget.recording,
    );

    final file = File(path);

    if (!await file.exists() || await file.length() == 0) {
      throw StateError(
        'The recording is missing or empty.',
      );
    }

    return path;
  }

  double? _playbackProgress(Duration position) {
    if (!widget.isPlaying) return null;

    final duration = widget.recording.hasMeasuredDuration
        ? widget.recording.effectiveDuration
        : widget.playbackDuration ?? widget.recording.effectiveDuration;

    if (duration.inMicroseconds <= 0) {
      return null;
    }

    return (position.inMicroseconds / duration.inMicroseconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metadata = widget.recording.audioMetadata;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        Text(
          'Measured audio waveform',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        FutureBuilder<String>(
          future: _pathFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Column(
                children: [
                  const Text(
                    'Unable to access this recording '
                    'for audio analysis.',
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pathFuture = _resolvePath();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              );
            }

            final path = snapshot.data!;

            return StreamBuilder<Duration>(
              stream: widget.isPlaying ? widget.positionStream : null,
              builder: (context, positionSnapshot) {
                return AudioWaveformPreview(
                  key: ValueKey(path),
                  filePath: path,
                  playbackProgress: _playbackProgress(
                    positionSnapshot.data ?? Duration.zero,
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),
        if (metadata != null)
          AudioMetadataPanel(
            metadata: metadata,
          )
        else
          Text(
            'Technical audio metadata is unavailable '
            'for this older recording. Playback and '
            'supported waveform analysis remain available.',
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 8),
        Text(
          'Audio analysis does not modify your original '
          'recording or identify the source of individual '
          'sounds.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
