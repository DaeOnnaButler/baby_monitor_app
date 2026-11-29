import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/audio_recording.dart';

class RecordingStorageService {
  Future<Directory> _getRecordingsDirectory() async {
    final appDirectory = await getApplicationSupportDirectory();

    final directory = Directory(
      '${appDirectory.path}/soundscope_recordings',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<AudioRecording> saveRecording({
    required String sourcePath,
    required DateTime createdAt,
    required Duration duration,
    String name = '',
    String notes = '',
    bool isFavorite = false,
  }) async {
    final directory = await _getRecordingsDirectory();
    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists() || await sourceFile.length() == 0) {
      throw FileSystemException(
        'Recording is missing or empty.',
      );
    }

    final id = '${DateTime.now().microsecondsSinceEpoch}_'
        '${Random.secure().nextInt(1 << 32)}';

    final fileName = '$id.m4a';

    final recordingName = name.trim().isEmpty
        ? DateFormat('MMMM d, yyyy – h:mm a').format(createdAt.toLocal())
        : name.trim();
    final recording = AudioRecording(
      id: id,
      name: recordingName,
      fileName: fileName,
      createdAt: createdAt,
      duration: duration,
      notes: notes.trim(),
      isFavorite: isFavorite,
    );

    final destination = File(
      '${directory.path}/$fileName',
    );

    final metadataFile = File(
      '${directory.path}/$id.json',
    );

    final temporaryMetadata = File(
      '${metadataFile.path}.tmp',
    );

    try {
      await sourceFile.copy(destination.path);

      await temporaryMetadata.writeAsString(
        jsonEncode(recording.toJson()),
        flush: true,
      );

      await temporaryMetadata.rename(metadataFile.path);

      return recording;
    } catch (_) {
      if (await destination.exists()) {
        await destination.delete();
      }

      if (await temporaryMetadata.exists()) {
        await temporaryMetadata.delete();
      }

      rethrow;
    }
  }

  Future<List<AudioRecording>> getRecordings() async {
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
  }

  Future<String> getRecordingPath(
    AudioRecording recording,
  ) async {
    final directory = await _getRecordingsDirectory();

    return '${directory.path}/${recording.fileName}';
  }

  Future<void> updateRecording(
    AudioRecording recording,
  ) async {
    final directory = await _getRecordingsDirectory();

    final metadataFile = File(
      '${directory.path}/${recording.id}.json',
    );

    final temporaryFile = File(
      '${metadataFile.path}.tmp',
    );

    await temporaryFile.writeAsString(
      jsonEncode(recording.toJson()),
      flush: true,
    );

    await temporaryFile.rename(metadataFile.path);
  }

  Future<void> deleteRecording(
    AudioRecording recording,
  ) async {
    final directory = await _getRecordingsDirectory();

    final audioFile = File(
      '${directory.path}/${recording.fileName}',
    );

    final metadataFile = File(
      '${directory.path}/${recording.id}.json',
    );

    if (await audioFile.exists()) {
      await audioFile.delete();
    }

    if (await metadataFile.exists()) {
      await metadataFile.delete();
    }
  }
}
