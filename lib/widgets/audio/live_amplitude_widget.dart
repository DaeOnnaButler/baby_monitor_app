import 'package:flutter/material.dart';

class LiveAmplitudeWidget extends StatelessWidget {
  final List<double> readings;
  final double minimumDb;
  final bool monitoringUnavailable;

  const LiveAmplitudeWidget({
    super.key,
    required this.readings,
    this.minimumDb = -60.0,
    this.monitoringUnavailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final latest = readings.isEmpty ? null : readings.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.mic,
              color: colors.error,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Live microphone amplitude',
                style: theme.textTheme.titleSmall,
              ),
            ),
            Text(
              latest == null ? '-- dBFS' : '${latest.toStringAsFixed(1)} dBFS',
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 130,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: readings.isEmpty
                ? Center(
                    child: Text(
                      monitoringUnavailable
                          ? 'Microphone levels unavailable'
                          : 'Waiting for microphone readings...',
                      textAlign: TextAlign.center,
                    ),
                  )
                : CustomPaint(
                    painter: _LiveAmplitudePainter(
                      readings: readings,
                      minimumDb: minimumDb,
                      color: colors.error,
                      gridColor: colors.outlineVariant,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        if (monitoringUnavailable && readings.isNotEmpty)
          const Text(
            'Microphone levels are temporarily unavailable.',
          ),
        Text(
          'Recent microphone levels on a dBFS scale.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Not a raw audio waveform or a measurement '
          'of fetal health.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _LiveAmplitudePainter extends CustomPainter {
  final List<double> readings;
  final double minimumDb;
  final Color color;
  final Color gridColor;

  const _LiveAmplitudePainter({
    required this.readings,
    required this.minimumDb,
    required this.color,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    if (readings.isEmpty) return;

    final barWidth = size.width / 100;
    final startX = size.width - readings.length * barWidth;

    final barPaint = Paint()
      ..color = color
      ..strokeWidth = (barWidth * 0.65).clamp(0.5, 4.0).toDouble()
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < readings.length; i++) {
      final level =
          ((readings[i] - minimumDb) / -minimumDb).clamp(0.0, 1.0).toDouble();

      final height = level * (size.height - 12);
      final x = startX + (i + 0.5) * barWidth;

      canvas.drawLine(
        Offset(x, size.height - 6),
        Offset(x, size.height - 6 - height),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _LiveAmplitudePainter oldDelegate,
  ) {
    return oldDelegate.readings != readings ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.minimumDb != minimumDb;
  }
}
