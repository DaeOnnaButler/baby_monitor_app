import 'dart:io';

import '../../models/audio/audio_format.dart';
import '../../models/audio/audio_metadata.dart';

import 'wav_inspection_service.dart';
import 'audio_integrity_service.dart';

/// Extracts technical metadata from supported audio files.
///
/// Requested recording settings are preserved separately
/// from properties measured directly from the file.
///
/// Unsupported files are preserved without inventing
/// technical audio properties.
class AudioMetadataInspectionService {
  final WavInspectionService _wavInspector;
  final AudioIntegrityService _integrityService;

  const AudioMetadataInspectionService({
    WavInspectionService wavInspector = const WavInspectionService(),
    AudioIntegrityService integrityService = const AudioIntegrityService(),
  })  : _wavInspector = wavInspector,
        _integrityService = integrityService;

  Future<AudioMetadata> inspectFile(
    String filePath, {
    AudioMetadata? existingMetadata,
  }) async {
    final file = File(filePath);

    if (!await file.exists()) {
      throw FileSystemException(
        'Audio file could not be found.',
        filePath,
      );
    }

    final fileSize = await file.length();

    if (fileSize == 0) {
      throw FormatException(
        'Cannot inspect an empty audio file.',
      );
    }

    final checksum = await _integrityService.calculateFileChecksum(
      filePath,
    );

    final suppliedChecksum = existingMetadata?.sha256Checksum;

    if (suppliedChecksum != null &&
        !_integrityService.checksumsMatch(
          suppliedChecksum,
          checksum,
        )) {
      throw StateError(
        'Audio contents do not match the existing checksum.',
      );
    }

    final suppliedSize = existingMetadata?.fileSizeBytes;

    if (suppliedSize != null && suppliedSize != fileSize) {
      throw StateError(
        'Audio contents do not match the existing file size.',
      );
    }

    final isWave = await _hasWaveSignature(file);

    final metadata = <String, dynamic>{
      ...?existingMetadata?.toJson(),

      // Reset technical properties so unsupported
      // formats do not inherit unverified measurements.
      'detectedFormat': AudioFormat.unknown.name,
      'codec': null,
      'sampleRate': null,
      'numChannels': null,
      'bitsPerSample': null,
      'bitRate': null,
      'durationMicroseconds': null,
      'inspectedAt': null,

      'fileSizeBytes': fileSize,
      'sha256Checksum': checksum,
    };

    if (isWave) {
      final info = await _wavInspector.inspectFile(
        filePath,
      );

      metadata.addAll({
        'detectedFormat': AudioFormat.wav.name,
        'codec': info.codec,
        'sampleRate': info.sampleRate,
        'numChannels': info.numChannels,
        'bitsPerSample': info.bitsPerSample,
        'bitRate': info.bitRate,
        'durationMicroseconds': info.duration.inMicroseconds,
        'fileSizeBytes': info.fileSizeBytes,
        'inspectedAt': DateTime.now().toUtc().toIso8601String(),
      });
    }

    final finalSize = await file.length();

    final finalChecksum = await _integrityService.calculateFileChecksum(
      filePath,
    );

    if (finalSize != fileSize ||
        !_integrityService.checksumsMatch(
          checksum,
          finalChecksum,
        )) {
      throw StateError(
        'Audio contents changed during inspection.',
      );
    }

    return AudioMetadata.fromJson(metadata);
  }

  /// Identifies RIFF/WAVE containers from binary signatures
  /// rather than relying on the filename extension.
  Future<bool> _hasWaveSignature(File file) async {
    final reader = await file.open(
      mode: FileMode.read,
    );

    try {
      final header = await reader.read(12);

      if (header.length < 12) {
        return false;
      }

      final container = String.fromCharCodes(
        header.sublist(0, 4),
      );

      final format = String.fromCharCodes(
        header.sublist(8, 12),
      );

      return container == 'RIFF' && format == 'WAVE';
    } finally {
      await reader.close();
    }
  }
}
