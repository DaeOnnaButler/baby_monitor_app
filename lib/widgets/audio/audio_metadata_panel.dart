import 'package:flutter/material.dart';

import '../../models/audio/audio_metadata.dart';
import '../../models/audio/audio_format.dart';
import '../../models/audio/audio_source.dart';
import '../../models/audio/audio_inspection_status.dart';

class AudioMetadataPanel extends StatelessWidget {
  final AudioMetadata metadata;

  const AudioMetadataPanel({
    super.key,
    required this.metadata,
  });

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';

    final local = date.toLocal();

    String pad(int value) => value.toString().padLeft(2, '0');

    return '${local.year}-${pad(local.month)}-'
        '${pad(local.day)} '
        '${pad(local.hour)}:${pad(local.minute)}:'
        '${pad(local.second)}';
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return 'Unknown';

    final seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

    return '${seconds.toStringAsFixed(2)} seconds';
  }

  String _formatChannels(int? channels) {
    if (channels == null) return 'Unknown';
    if (channels == 1) return 'Mono (1)';
    if (channels == 2) return 'Stereo (2)';

    return '$channels channels';
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null) return 'Unknown';

    if (bytes < 1000) {
      return '$bytes bytes';
    }

    if (bytes < 1000000) {
      return '${(bytes / 1000).toStringAsFixed(2)} KB';
    }

    return '${(bytes / 1000000).toStringAsFixed(2)} MB';
  }

  Widget _property(
    BuildContext context,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: SelectableText(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 16,
        bottom: 8,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colors.outlineVariant,
        ),
      ),
      child: ExpansionTile(
        leading: Icon(
          Icons.info_outline,
          color: colors.primary,
        ),
        title: const Text('Audio information'),
        subtitle: Text(
          metadata.hasSuccessfulInspection
              ? 'Technical metadata available'
              : 'Technical metadata may be limited',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          20,
        ),
        children: [
          _section(context, 'Recording source'),
          _property(
            context,
            'Source',
            metadata.source.label,
          ),
          _property(
            context,
            'Original filename',
            metadata.originalFileName ?? 'Unknown',
          ),
          _property(
            context,
            'Recording device',
            metadata.deviceName ?? 'Unknown',
          ),
          _property(
            context,
            'Acquisition date',
            _formatDate(metadata.acquiredAt),
          ),
          if (metadata.isImported)
            _property(
              context,
              'Import date',
              _formatDate(metadata.importedAt),
            ),
          const Divider(),
          _section(context, 'Technical properties'),
          _property(
            context,
            'Detected format',
            metadata.detectedFormat.label,
          ),
          _property(
            context,
            'Codec',
            metadata.codec ?? 'Unknown',
          ),
          _property(
            context,
            'Sample rate',
            metadata.sampleRate == null
                ? 'Unknown'
                : '${metadata.sampleRate} Hz',
          ),
          _property(
            context,
            'Channels',
            _formatChannels(metadata.numChannels),
          ),
          _property(
            context,
            'Bit depth',
            metadata.bitsPerSample == null
                ? 'Unknown'
                : '${metadata.bitsPerSample}-bit',
          ),
          _property(
            context,
            'Bit rate',
            metadata.bitRate == null
                ? 'Unknown'
                : '${metadata.bitRate} bits/sec',
          ),
          _property(
            context,
            'Measured duration',
            _formatDuration(
              metadata.hasSuccessfulInspection ? metadata.duration : null,
            ),
          ),
          _property(
            context,
            'File size',
            _formatFileSize(metadata.fileSizeBytes),
          ),
          _property(
            context,
            'Nyquist frequency',
            metadata.nyquistFrequency == null
                ? 'Unknown'
                : '${metadata.nyquistFrequency!.toStringAsFixed(1)} Hz',
          ),
          const Divider(),
          _section(context, 'Inspection and integrity'),
          _property(
            context,
            'Inspection status',
            metadata.inspectionStatus.label,
          ),
          _property(
            context,
            'Inspection attempted',
            _formatDate(
              metadata.inspectionAttemptedAt,
            ),
          ),
          _property(
            context,
            'Checksum recorded',
            metadata.hasIntegrityChecksum ? 'Yes — SHA-256' : 'Not available',
          ),
          if (metadata.sha256Checksum != null) ...[
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('SHA-256 checksum'),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                metadata.sha256Checksum!,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
            ),
          ],
          if (metadata.hasInspectionMessage) ...[
            const SizedBox(height: 12),
            Text(
              metadata.inspectionMessage!,
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (metadata.requiresCaptureReview) ...[
            const Divider(),
            _section(context, 'Capture review'),
            _property(
              context,
              'Interrupted',
              metadata.wasInterrupted ? 'Yes' : 'No',
            ),
            _property(
              context,
              'Recovered audio',
              metadata.wasRecovered == true ? 'Yes' : 'Not confirmed',
            ),
            if (metadata.hasCaptureWarning) Text(metadata.captureWarning!),
          ],
          const SizedBox(height: 16),
          Text(
            'Technical metadata describes the audio file. '
            'It does not establish fetal signal detection '
            'or fetal health.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
