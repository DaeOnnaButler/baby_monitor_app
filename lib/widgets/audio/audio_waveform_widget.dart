import 'package:flutter/material.dart';

import '../../models/audio/waveform_data.dart';

/// Displays measured minimum and maximum PCM amplitudes.
class AudioWaveformWidget extends StatelessWidget {
  final WaveformData waveform;
  final double height;
  final double? playbackProgress;
  final bool showRms;

  const AudioWaveformWidget({
    super.key,
    required this.waveform,
    this.height = 120,
    this.playbackProgress,
    this.showRms = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (waveform.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text('No audio samples available'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Measured audio waveform, '
              '${waveform.durationSeconds.toStringAsFixed(1)} '
              'seconds, channel ${waveform.channelIndex + 1}',
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: CustomPaint(
              painter: _AudioWaveformPainter(
                waveform: waveform,
                waveformColor: colors.primary,
                rmsColor: colors.secondary,
                axisColor: colors.onSurfaceVariant,
                progressColor: colors.tertiary,
                playbackProgress: playbackProgress,
                showRms: showRms,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0.0 s',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              '${waveform.durationSeconds.toStringAsFixed(1)} s',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Measured PCM waveform · '
          'Channel ${waveform.channelIndex + 1}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _AudioWaveformPainter extends CustomPainter {
  final WaveformData waveform;

  final Color waveformColor;
  final Color rmsColor;
  final Color axisColor;
  final Color progressColor;

  final double? playbackProgress;
  final bool showRms;

  const _AudioWaveformPainter({
    required this.waveform,
    required this.waveformColor,
    required this.rmsColor,
    required this.axisColor,
    required this.progressColor,
    required this.playbackProgress,
    required this.showRms,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waveform.isEmpty || size.isEmpty) {
      return;
    }

    final centerY = size.height / 2;
    final amplitudeHeight = size.height * 0.46;

    final axisPaint = Paint()
      ..color = axisColor.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      axisPaint,
    );

    final waveformPaint = Paint()
      ..color = waveformColor.withValues(alpha: 0.8)
      ..strokeCap = StrokeCap.round
      ..strokeWidth =
          (size.width / waveform.pointCount * 0.75).clamp(0.5, 4.0).toDouble();

    final rmsPaint = Paint()
      ..color = rmsColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (final point in waveform.points) {
      final centerFrame = point.startFrame + point.frameCount / 2;

      final x = centerFrame / waveform.totalFrames * size.width;

      final top = centerY - point.maximum * amplitudeHeight;

      final bottom = centerY - point.minimum * amplitudeHeight;

      if (top == bottom) {
        canvas.drawCircle(
          Offset(x, top),
          waveformPaint.strokeWidth / 2,
          waveformPaint,
        );
      } else {
        canvas.drawLine(
          Offset(x, top),
          Offset(x, bottom),
          waveformPaint,
        );
      }

      if (showRms) {
        final rmsHeight = point.rms * amplitudeHeight;

        canvas.drawLine(
          Offset(x, centerY - rmsHeight),
          Offset(x, centerY + rmsHeight),
          rmsPaint,
        );
      }
    }

    final progress = playbackProgress;

    if (progress != null && progress.isFinite) {
      final x = progress.clamp(0.0, 1.0).toDouble() * size.width;

      final progressPaint = Paint()
        ..color = progressColor
        ..strokeWidth = 2;

      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _AudioWaveformPainter oldDelegate,
  ) {
    return oldDelegate.waveform != waveform ||
        oldDelegate.waveformColor != waveformColor ||
        oldDelegate.rmsColor != rmsColor ||
        oldDelegate.axisColor != axisColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.playbackProgress != playbackProgress ||
        oldDelegate.showRms != showRms;
  }
}
