import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/audio/audio_metadata.dart';
import '../core/audio/audio_file_naming.dart';
import '../models/audio_recording.dart';
import 'pregnancy_storage_service.dart';

class RecordingStorageService {
  final Directory? _appDirectoryOverride;
  final PregnancyStorageService _pregnancyStorage;

  // Shared queue prevents overlapping recording
  // metadata writes within the application isolate.

  static Future<void> _operationQueue = Future<void>.value();

  RecordingStorageService()
      : _appDirectoryOverride = null,
        _pregnancyStorage = PregnancyStorageService();

  RecordingStorageService.forTesting({
    required Directory appDirectory,
    required PregnancyStorageService pregnancyStorage,
  })  : _appDirectoryOverride = appDirectory,
        _pregnancyStorage = pregnancyStorage;

  Future<T> _enqueue<T>(
    Future<T> Function() operation,
  ) {
    final result = _operationQueue.then(
      (_) => operation(),
    );

    _operationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  Future<Directory> _getRecordingsDirectory() async {
    final appDirectory =
        _appDirectoryOverride ?? await getApplicationSupportDirectory();

    final directory = Directory(
      '${appDirectory.path}/soundscope_recordings',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  // Validate pregnancy and baby associations.

  Future<void> _validateAssociations({
    required String? pregnancyId,
    required List<String> babyIds,
  }) async {
    if (pregnancyId == null) {
      if (babyIds.isNotEmpty) {
        throw ArgumentError(
          'Select a pregnancy before selecting babies.',
        );
      }

      return;
    }

    await _pregnancyStorage.loadPregnancies();

    final pregnancy = _pregnancyStorage.getPregnancyById(
      pregnancyId,
    );

    if (pregnancy == null) {
      throw StateError(
        'The selected pregnancy could not be found.',
      );
    }

    final validBabyIds = pregnancy.babies.map((baby) => baby.id).toSet();

    for (final babyId in babyIds) {
      if (!validBabyIds.contains(babyId)) {
        throw ArgumentError(
          'A selected baby does not belong '
          'to this pregnancy.',
        );
      }
    }
  }

  // Read one existing recording.

  Future<AudioRecording> _readRecording(
    Directory directory,
    String recordingId,
  ) async {
    final metadataFile = File(
      '${directory.path}/$recordingId.json',
    );

    if (!await metadataFile.exists()) {
      throw StateError(
        'The recording could not be found.',
      );
    }

    final content = await metadataFile.readAsString();

    final recording = AudioRecording.fromJson(
      jsonDecode(content) as Map<String, dynamic>,
    );

    if (recording.id != recordingId) {
      throw StateError(
        'Recording metadata does not match '
        'the requested recording.',
      );
    }

    return recording;
  }

  // Save metadata using a temporary file.

  Future<void> _writeMetadata(
    Directory directory,
    AudioRecording recording,
  ) async {
    final metadataFile = File(
      '${directory.path}/${recording.id}.json',
    );

    final temporaryFile = File(
      '${metadataFile.path}.tmp',
    );

    try {
      await temporaryFile.writeAsString(
        jsonEncode(recording.toJson()),
        flush: true,
      );

      await temporaryFile.rename(
        metadataFile.path,
      );
    } catch (_) {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      rethrow;
    }
  }

  // Save a new audio recording.

  Future<AudioRecording> saveRecording({
    required String sourcePath,
    required DateTime createdAt,
    required Duration duration,
    String name = '',
    String notes = '',
    bool isFavorite = false,
    AudioMetadata? audioMetadata,
    String? pregnancyId,
    List<String> babyIds = const [],
  }) {
    final selectedBabyIds = List<String>.of(babyIds);

    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final sourceFile = File(sourcePath);

      if (!await sourceFile.exists() || await sourceFile.length() == 0) {
        throw FileSystemException(
          'Recording is missing or empty.',
        );
      }

      await _validateAssociations(
        pregnancyId: pregnancyId,
        babyIds: selectedBabyIds,
      );

      final id = '${DateTime.now().microsecondsSinceEpoch}_'
          '${Random.secure().nextInt(1 << 32)}';

      final fileName = AudioFileNaming.buildStorageFileName(
        recordingId: id,
        sourcePath: sourcePath,
      );

      final recordingName = name.trim().isEmpty
          ? DateFormat(
              'MMMM d, yyyy – h:mm a',
            ).format(createdAt.toLocal())
          : name.trim();

      final recording = AudioRecording(
        id: id,
        name: recordingName,
        fileName: fileName,
        createdAt: createdAt,
        duration: duration,
        notes: notes.trim(),
        isFavorite: isFavorite,
        audioMetadata: audioMetadata,
        pregnancyId: pregnancyId,
        babyIds: selectedBabyIds,
      );

      final destination = File(
        '${directory.path}/$fileName',
      );

      try {
        await sourceFile.copy(
          destination.path,
        );

        await _writeMetadata(
          directory,
          recording,
        );

        return recording;
      } catch (_) {
        if (await destination.exists()) {
          await destination.delete();
        }

        rethrow;
      }
    });
  }

  // Load all saved recordings.

  Future<List<AudioRecording>> getRecordings() {
    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final recordings = <AudioRecording>[];

      await for (final entity in directory.list()) {
        if (entity is File && entity.path.endsWith('.json')) {
          final content = await entity.readAsString();

          final recording = AudioRecording.fromJson(
            jsonDecode(content) as Map<String, dynamic>,
          );

          recordings.add(recording);
        }
      }

      recordings.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return recordings;
    });
  }

  // Load recordings associated with one pregnancy.

  Future<List<AudioRecording>> getRecordingsForPregnancy(
    String pregnancyId,
  ) async {
    final recordings = await getRecordings();

    return recordings
        .where(
          (recording) => recording.belongsToPregnancy(
            pregnancyId,
          ),
        )
        .toList();
  }

  // Load recordings associated with one baby.

  Future<List<AudioRecording>> getRecordingsForBaby(
    String babyId,
  ) async {
    final recordings = await getRecordings();

    return recordings
        .where(
          (recording) => recording.belongsToBaby(babyId),
        )
        .toList();
  }

  // Load recordings without pregnancy associations.

  Future<List<AudioRecording>> getUnassignedRecordings() async {
    final recordings = await getRecordings();

    return recordings
        .where(
          (recording) => recording.isUnassigned,
        )
        .toList();
  }

  // Retrieve a recording by its unique ID.

  Future<AudioRecording> getRecordingById(
    String recordingId,
  ) {
    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      return _readRecording(
        directory,
        recordingId,
      );
    });
  }

  // Retrieve the original audio file path.

  Future<String> getRecordingPath(
    AudioRecording recording,
  ) async {
    final directory = await _getRecordingsDirectory();

    return '${directory.path}/${recording.fileName}';
  }

  // Update ordinary recording metadata.
  // Pregnancy associations are changed separately.

  Future<void> updateRecording(
    AudioRecording recording,
  ) {
    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final existing = await _readRecording(
        directory,
        recording.id,
      );

      final updated = existing.copyWith(
        name: recording.name,
        notes: recording.notes,
        isFavorite: recording.isFavorite,
      );

      await _writeMetadata(
        directory,
        updated,
      );
    });
  }

  // Assign or reassign a recording.
  // The original audio file is not modified.

  Future<AudioRecording> assignRecording({
    required String recordingId,
    required String pregnancyId,
    List<String> babyIds = const [],
  }) {
    final selectedBabyIds = List<String>.of(babyIds);

    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final existing = await _readRecording(
        directory,
        recordingId,
      );

      await _validateAssociations(
        pregnancyId: pregnancyId,
        babyIds: selectedBabyIds,
      );

      final updated = existing.copyWith(
        pregnancyId: pregnancyId,
        babyIds: selectedBabyIds,
      );

      await _writeMetadata(
        directory,
        updated,
      );

      return updated;
    });
  }

  // Remove pregnancy and baby associations
  // without deleting the recording.

  Future<AudioRecording> unassignRecording(
    String recordingId,
  ) {
    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final existing = await _readRecording(
        directory,
        recordingId,
      );

      final updated = existing.copyWith(
        clearPregnancy: true,
      );

      await _writeMetadata(
        directory,
        updated,
      );

      return updated;
    });
  }

  // Permanently delete an individual recording.

  Future<void> deleteRecording(
    AudioRecording recording,
  ) {
    return _enqueue(() async {
      final directory = await _getRecordingsDirectory();

      final metadataFile = File(
        '${directory.path}/${recording.id}.json',
      );

      if (!await metadataFile.exists()) {
        return;
      }

      final existing = await _readRecording(
        directory,
        recording.id,
      );

      final audioFile = File(
        '${directory.path}/${existing.fileName}',
      );

      if (await audioFile.exists()) {
        await audioFile.delete();
      }

      await metadataFile.delete();
    });
  }
}
