import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/audio/audio_file_naming.dart';
import '../../models/audio/audio_format.dart';
import '../../models/audio/audio_import_policy.dart';
import '../../models/audio/audio_import_exception.dart';
import '../../models/audio/audio_metadata.dart';
import '../../models/audio/audio_source.dart';
import '../../models/audio/imported_audio.dart';

import 'audio_integrity_service.dart';
import 'audio_metadata_inspection_service.dart';

/// Imports external audio without modifying the source file.
class ExternalAudioImportService {
  final AudioImportPolicy policy;
  final Future<Directory> Function() _temporaryDirectoryProvider;

  final AudioIntegrityService _integrityService;

  final AudioMetadataInspectionService _inspectionService;

  ExternalAudioImportService({
    this.policy = AudioImportPolicy.standard,
    Future<Directory> Function()? temporaryDirectoryProvider,
    AudioIntegrityService integrityService = const AudioIntegrityService(),
    AudioMetadataInspectionService inspectionService =
        const AudioMetadataInspectionService(),
  })  : _temporaryDirectoryProvider =
            temporaryDirectoryProvider ?? getTemporaryDirectory,
        _integrityService = integrityService,
        _inspectionService = inspectionService;

  /// Prepares an external file for review and saving.
  ///
  /// The original file is never modified or deleted.
  Future<ImportedAudio> importFile({
    required String sourcePath,
    String? originalFileName,
    String? deviceName,
  }) async {
    policy.validate();

    final source = File(sourcePath);

    if (!await source.exists()) {
      throw const AudioImportException(
        reason: AudioImportFailure.sourceUnavailable,
        message: 'The selected audio file is unavailable.',
      );
    }

    final sourceSize = await source.length();

    if (sourceSize > policy.maximumFileSizeBytes) {
      throw AudioImportException(
        reason: AudioImportFailure.fileTooLarge,
        message: 'The selected audio exceeds the '
            '${policy.maximumFileSizeMb.toStringAsFixed(0)} '
            'MB import limit.',
      );
    }

    if (sourceSize == 0) {
      throw const AudioImportException(
        reason: AudioImportFailure.emptyFile,
        message: 'The selected audio file is empty.',
      );
    }

    final suppliedName = originalFileName?.trim();

    final fileName = suppliedName == null || suppliedName.isEmpty
        ? source.uri.pathSegments.last
        : suppliedName;

    final extension = AudioFileNaming.storageExtension(fileName);

    final sourceChecksum = await _integrityService.calculateFileChecksum(
      source.path,
    );

    final temporaryDirectory = await _temporaryDirectoryProvider();

    final importRoot = Directory(
      '${temporaryDirectory.path}/soundscope_imports',
    );

    await importRoot.create(recursive: true);

    final existingBytes = await _calculateTemporaryStorage(importRoot);

    if (!policy.allowsAdditionalStorage(
      existingBytes: existingBytes,
      incomingBytes: sourceSize,
    )) {
      throw AudioImportException(
        reason: AudioImportFailure.temporaryStorageLimit,
        message: 'Temporary audio storage is full. '
            'Save or discard existing imports before '
            'importing another recording.',
      );
    }

    // Each import receives its own unique directory.
    final sessionDirectory = await importRoot.createTemp('import_');

    final destination = File(
      '${sessionDirectory.path}/original.$extension',
    );

    try {
      await source.copy(destination.path);

      final copiedSize = await destination.length();

      final copiedChecksum = await _integrityService.calculateFileChecksum(
        destination.path,
      );

      final finalSourceSize = await source.length();

      final finalSourceChecksum = await _integrityService.calculateFileChecksum(
        source.path,
      );

      if (copiedSize != sourceSize ||
          finalSourceSize != sourceSize ||
          !_integrityService.checksumsMatch(
            sourceChecksum,
            copiedChecksum,
          ) ||
          !_integrityService.checksumsMatch(
            sourceChecksum,
            finalSourceChecksum,
          )) {
        throw const AudioImportException(
          reason: AudioImportFailure.integrityMismatch,
          message: 'The imported audio does not match '
              'the original source.',
        );
      }

      final initialMetadata = AudioMetadata(
        source: AudioSource.externalImport,
        originalFileName: fileName,
        detectedFormat: AudioFormat.unknown,
        deviceName: deviceName,
        importedAt: DateTime.now().toUtc(),
        fileSizeBytes: copiedSize,
        sha256Checksum: copiedChecksum,
      );

      final inspectedMetadata = await _inspectionService.inspectFile(
        destination.path,
        existingMetadata: initialMetadata,
        strict: false,
      );

      return ImportedAudio(
        localPath: destination.path,
        originalFileName: fileName,
        metadata: inspectedMetadata,
      );
    } catch (_) {
      // Only remove the temporary directory created
      // for this import operation.
      try {
        if (await sessionDirectory.exists()) {
          await sessionDirectory.delete(
            recursive: true,
          );
        }
      } catch (_) {
        // Preserve the original import exception.
      }

      rethrow;
    }
  }

  /// Removes expired, abandoned temporary import files.
  ///
  /// Call only when no import operation is running.
  /// Active and unsaved imports must be protected.
  Future<int> cleanupExpiredImports({
    required Set<String> protectedPaths,
    DateTime? now,
  }) async {
    policy.validate();

    final temporaryDirectory = await _temporaryDirectoryProvider();

    final importRoot = Directory(
      '${temporaryDirectory.path}/soundscope_imports',
    );

    if (!await importRoot.exists()) {
      return 0;
    }

    final referenceTime = now ?? DateTime.now();

    final resolvedRoot = await importRoot.resolveSymbolicLinks();

    final protectedCanonicalPaths = <String>{};

    for (final path in protectedPaths) {
      final file = File(path);

      if (await file.exists()) {
        protectedCanonicalPaths.add(
          await file.resolveSymbolicLinks(),
        );
      }
    }

    var removedCount = 0;

    await for (final entity in importRoot.list(
      followLinks: false,
    )) {
      if (entity is! Directory) continue;

      final resolvedSession = await entity.resolveSymbolicLinks();

      final session = Directory(resolvedSession);

      if (session.parent.path != resolvedRoot) {
        continue;
      }

      final sessionName =
          session.uri.pathSegments.where((part) => part.isNotEmpty).last;

      if (!sessionName.startsWith('import_')) {
        continue;
      }

      await for (final child in session.list(
        followLinks: false,
      )) {
        if (child is! File) continue;

        final resolvedFile = await child.resolveSymbolicLinks();

        final file = File(resolvedFile);

        if (file.parent.path != resolvedSession) {
          continue;
        }

        if (protectedCanonicalPaths.contains(
          resolvedFile,
        )) {
          continue;
        }

        final name = file.uri.pathSegments.last;

        if (!RegExp(r'^original\.[a-z0-9]+$').hasMatch(name)) {
          continue;
        }

        final stat = await file.stat();

        if (!policy.isExpired(
          createdAt: stat.modified,
          now: referenceTime,
        )) {
          continue;
        }

        await file.delete();

        removedCount++;
      }

      if (await session.list().isEmpty) {
        await session.delete();
      }
    }

    return removedCount;
  }

  /// Calculates storage occupied by temporary imports.
  Future<int> _calculateTemporaryStorage(
    Directory importRoot,
  ) async {
    if (!await importRoot.exists()) {
      return 0;
    }

    var totalBytes = 0;

    await for (final entity in importRoot.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File) {
        totalBytes += await entity.length();
      }
    }

    return totalBytes;
  }

  /// Removes an application-owned temporary import.
  ///
  /// Never deletes the external source file or a
  /// permanently saved recording.
  Future<void> discardImport(
    ImportedAudio importedAudio,
  ) async {
    final temporaryDirectory = await _temporaryDirectoryProvider();

    final importRoot = Directory(
      '${temporaryDirectory.path}/soundscope_imports',
    );

    final file = File(importedAudio.localPath);
    final sessionDirectory = file.parent;

    if (!await file.exists()) {
      return;
    }

    final resolvedRoot = await importRoot.resolveSymbolicLinks();

    final resolvedSession = await sessionDirectory.resolveSymbolicLinks();

    final resolvedFile = await file.resolveSymbolicLinks();

    final canonicalSession = Directory(resolvedSession);

    final canonicalFile = File(resolvedFile);

    final sessionName =
        canonicalSession.uri.pathSegments.where((part) => part.isNotEmpty).last;

    final fileName = canonicalFile.uri.pathSegments.last;

    if (canonicalSession.parent.path != resolvedRoot ||
        canonicalFile.parent.path != resolvedSession ||
        !sessionName.startsWith('import_') ||
        !RegExp(r'^original\.[a-z0-9]+$').hasMatch(fileName)) {
      throw ArgumentError(
        'Only application-owned temporary imports '
        'can be discarded.',
      );
    }

    await canonicalFile.delete();

    // Do not recursively remove unrelated files.
    if (await canonicalSession.list().isEmpty) {
      await canonicalSession.delete();
    }
  }
}
