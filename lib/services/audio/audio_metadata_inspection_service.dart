import 'dart:io';

import '../../core/audio/audio_inspection_exceptions.dart';
import '../../models/audio/audio_format.dart';
import '../../models/audio/audio_metadata.dart';
import '../../models/audio/audio_inspection_status.dart';

import 'wav_inspection_service.dart';
import 'audio_integrity_service.dart';

/// Extracts technical metadata from supported audio files
/// without modifying their original contents.
class AudioMetadataInspectionService {
  final WavInspectionService _wavInspector;
  final AudioIntegrityService _integrityService;

  const AudioMetadataInspectionService({
    WavInspectionService wavInspector = const WavInspectionService(),
    AudioIntegrityService integrityService = const AudioIntegrityService(),
  })  : _wavInspector = wavInspector,
        _integrityService = integrityService;

  /// Strict inspection propagates audio structure errors.
  ///
  /// Non-strict inspection records unsupported or invalid
  /// audio outcomes without discarding original recordings.
  ///
  /// Integrity and filesystem failures always propagate.
  Future<AudioMetadata> inspectFile(
    String filePath, {
    AudioMetadata? existingMetadata,
    bool strict = true,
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
      throw const FormatException(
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

    final attemptedAt = DateTime.now().toUtc();

    final metadata = <String, dynamic>{
      ...?existingMetadata?.toJson(),

      // Clear previously reported technical properties.
      'detectedFormat': AudioFormat.unknown.name,
      'codec': null,
      'sampleRate': null,
      'numChannels': null,
      'bitsPerSample': null,
      'bitRate': null,
      'durationMicroseconds': null,
      'inspectedAt': null,

      'inspectionStatus': AudioInspectionStatus.unsupportedFormat.name,
      'inspectionAttemptedAt': attemptedAt.toIso8601String(),
      'inspectionMessage':
          'Technical inspection is not supported for this file format.',

      'fileSizeBytes': fileSize,
      'sha256Checksum': checksum,
    };

    final isWave = await _hasWaveSignature(file);

    if (isWave) {
      // The container signature is recognized, but its
      // encoding and structural validity remain unverified.
      metadata['detectedFormat'] = AudioFormat.wav.name;

      try {
        final info = await _wavInspector.inspectFile(
          filePath,
        );

        if (info.fileSizeBytes != fileSize) {
          throw StateError(
            'Audio file size changed during inspection.',
          );
        }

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
          'inspectionStatus': AudioInspectionStatus.inspected.name,
          'inspectionMessage': null,
        });
      } on UnsupportedAudioFormatException catch (error) {
        if (strict) {
          rethrow;
        }

        metadata.addAll({
          'inspectionStatus': AudioInspectionStatus.unsupportedFormat.name,
          'inspectionMessage': error.message,
        });
      } on InvalidAudioStructureException catch (error) {
        if (strict) {
          rethrow;
        }

        metadata.addAll({
          'inspectionStatus': AudioInspectionStatus.invalidAudio.name,
          'inspectionMessage': error.message,
        });
      }
    }

    // Always verify that the original bytes remain unchanged,
    // including unsuccessful non-strict inspections.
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

  /// Recognizes supported and unsupported WAVE containers
  /// from their binary signatures, not filename extensions.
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

      const waveContainers = {
        'RIFF',
        'RIFX',
        'RF64',
        'BW64',
      };

      return waveContainers.contains(container) && format == 'WAVE';
    } finally {
      await reader.close();
    }
  }
}
