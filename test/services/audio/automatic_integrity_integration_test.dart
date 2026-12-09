import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/audio/audio_metadata.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_format.dart';
import 'package:fetal_monitoring_app_new/models/audio/audio_source.dart';
import 'package:fetal_monitoring_app_new/models/audio_recording.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/recording_storage_service.dart';

void main() {
  late Directory temporaryDirectory;
  late PregnancyStorageService pregnancyStorage;
  late RecordingStorageService recordingStorage;
  late File sourceFile;

  final recordingDate = DateTime.utc(2026, 12, 8);

  final originalBytes = utf8.encode('abc');

  const expectedChecksum = 'ba7816bf8f01cfea414140de5dae2223'
      'b00361a396177a9cb410ff61f20015ad';

  final incorrectChecksum = List.filled(64, '0').join();

  Future<AudioRecording> saveRecording({
    AudioMetadata? metadata,
  }) {
    return recordingStorage.saveRecording(
      sourcePath: sourceFile.path,
      createdAt: recordingDate,
      duration: const Duration(seconds: 10),
      name: 'Integrity test recording',
      audioMetadata: metadata,
    );
  }

  Future<File> storedFile(AudioRecording recording) async {
    final path = await recordingStorage.getRecordingPath(
      recording,
    );

    return File(path);
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_automatic_integrity_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );

    recordingStorage = RecordingStorageService.forTesting(
      appDirectory: temporaryDirectory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();

    sourceFile = File(
      '${temporaryDirectory.path}/original.wav',
    );

    await sourceFile.writeAsBytes(
      originalBytes,
      flush: true,
    );
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Automatic checksum generation', () {
    test('generates a checksum without supplied metadata', () async {
      final recording = await saveRecording();

      expect(
        recording.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );
    });

    test('automatically measures the file size', () async {
      final recording = await saveRecording();

      expect(
        recording.audioMetadata!.fileSizeBytes,
        originalBytes.length,
      );
    });

    test('preserves the original audio bytes', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      expect(
        await file.readAsBytes(),
        originalBytes,
      );
    });

    test('does not modify the source file', () async {
      await saveRecording();

      expect(
        await sourceFile.readAsBytes(),
        originalBytes,
      );
    });

    test('does not invent detected audio properties', () async {
      final recording = await saveRecording();
      final metadata = recording.audioMetadata!;

      expect(metadata.detectedFormat, AudioFormat.unknown);
      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.hasBeenInspected, isFalse);
    });

    test('identical source files receive identical checksums', () async {
      final first = await saveRecording();
      final second = await saveRecording();

      expect(first.id, isNot(second.id));

      expect(
        first.audioMetadata!.sha256Checksum,
        second.audioMetadata!.sha256Checksum,
      );
    });
  });

  group('Supplied metadata verification', () {
    test('accepts a matching supplied checksum', () async {
      final recording = await saveRecording(
        metadata: AudioMetadata(
          sha256Checksum: expectedChecksum,
        ),
      );

      expect(
        recording.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );
    });

    test('accepts an uppercase supplied checksum', () async {
      final recording = await saveRecording(
        metadata: AudioMetadata(
          sha256Checksum: expectedChecksum.toUpperCase(),
        ),
      );

      expect(
        recording.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );
    });

    test('rejects a mismatched supplied checksum', () async {
      await expectLater(
        saveRecording(
          metadata: AudioMetadata(
            sha256Checksum: incorrectChecksum,
          ),
        ),
        throwsStateError,
      );
    });

    test('accepts a matching supplied file size', () async {
      final recording = await saveRecording(
        metadata: AudioMetadata(
          fileSizeBytes: originalBytes.length,
        ),
      );

      expect(
        recording.audioMetadata!.fileSizeBytes,
        originalBytes.length,
      );
    });

    test('rejects a mismatched supplied file size', () async {
      await expectLater(
        saveRecording(
          metadata: AudioMetadata(
            fileSizeBytes: 999,
          ),
        ),
        throwsStateError,
      );
    });

    test('preserves supplied acquisition metadata', () async {
      final recording = await saveRecording(
        metadata: AudioMetadata(
          source: AudioSource.externalImport,
          originalFileName: 'External recording.wav',
          importedAt: recordingDate,
          deviceName: 'Synthetic test device',
        ),
      );

      final metadata = recording.audioMetadata!;

      expect(metadata.source, AudioSource.externalImport);
      expect(
        metadata.originalFileName,
        'External recording.wav',
      );
      expect(metadata.importedAt, recordingDate);
      expect(metadata.deviceName, 'Synthetic test device');
      expect(metadata.sha256Checksum, expectedChecksum);
      expect(metadata.fileSizeBytes, originalBytes.length);
    });

    test('failed checksum validation leaves no recording', () async {
      await expectLater(
        saveRecording(
          metadata: AudioMetadata(
            sha256Checksum: incorrectChecksum,
          ),
        ),
        throwsStateError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    test('failed size validation leaves no recording', () async {
      await expectLater(
        saveRecording(
          metadata: AudioMetadata(
            fileSizeBytes: 999,
          ),
        ),
        throwsStateError,
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    test('failed validation leaves no orphaned audio files', () async {
      await expectLater(
        saveRecording(
          metadata: AudioMetadata(
            sha256Checksum: incorrectChecksum,
          ),
        ),
        throwsStateError,
      );

      final files = await temporaryDirectory
          .list(recursive: true)
          .where((entity) => entity is File)
          .toList();

      final unexpectedAudioFiles = files.where(
        (entity) =>
            entity.path.endsWith('.wav') && entity.path != sourceFile.path,
      );

      expect(unexpectedAudioFiles, isEmpty);
    });
  });

  group('Stored recording integrity verification', () {
    test('verifies an unchanged recording', () async {
      final recording = await saveRecording();

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('detects modified recording contents', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await file.writeAsBytes(
        utf8.encode('xyz'),
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isFalse,
      );
    });

    test('detects appended bytes', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await file.writeAsBytes(
        [1, 2, 3],
        mode: FileMode.append,
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isFalse,
      );
    });

    test('detects truncated audio files', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await file.writeAsBytes(
        [originalBytes.first],
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isFalse,
      );
    });

    test('reports missing stored audio files', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await file.delete();

      await expectLater(
        recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('verification does not modify audio contents', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await recordingStorage.verifyRecordingIntegrity(
        recording.id,
      );

      expect(
        await file.readAsBytes(),
        originalBytes,
      );
    });

    test('restoring original bytes restores integrity', () async {
      final recording = await saveRecording();
      final file = await storedFile(recording);

      await file.writeAsBytes([1, 2, 3], flush: true);

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isFalse,
      );

      await file.writeAsBytes(
        originalBytes,
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('legacy recordings without checksums return null', () async {
      final recording = await saveRecording();

      final directory = Directory(
        '${temporaryDirectory.path}/soundscope_recordings',
      );

      final metadataFile = File(
        '${directory.path}/${recording.id}.json',
      );

      final json = jsonDecode(
        await metadataFile.readAsString(),
      ) as Map<String, dynamic>;

      json.remove('audioMetadata');

      await metadataFile.writeAsString(
        jsonEncode(json),
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isNull,
      );
    });
  });

  group('Integrity metadata lifecycle', () {
    test('renaming preserves the checksum', () async {
      final recording = await saveRecording();

      await recordingStorage.updateRecording(
        recording.copyWith(
          name: 'Renamed recording',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        recording.id,
      );

      expect(restored.name, 'Renamed recording');
      expect(
        restored.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );
    });

    test('editing notes preserves the checksum', () async {
      final recording = await saveRecording();

      await recordingStorage.updateRecording(
        recording.copyWith(
          notes: 'Updated personal notes',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        recording.id,
      );

      expect(
        restored.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );
    });

    test('changing favorite status preserves integrity', () async {
      final recording = await saveRecording();

      await recordingStorage.updateRecording(
        recording.copyWith(isFavorite: true),
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('pregnancy assignment preserves the checksum', () async {
      final recording = await saveRecording();

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final assigned = await recordingStorage.assignRecording(
        recordingId: recording.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      expect(
        assigned.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('pregnancy unassignment preserves integrity', () async {
      final recording = await saveRecording();

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      await recordingStorage.assignRecording(
        recordingId: recording.id,
        pregnancyId: pregnancy.id,
      );

      await recordingStorage.unassignRecording(
        recording.id,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('checksum persists after storage restart', () async {
      final recording = await saveRecording();

      final restartedStorage = RecordingStorageService.forTesting(
        appDirectory: temporaryDirectory,
        pregnancyStorage: pregnancyStorage,
      );

      final restored = await restartedStorage.getRecordingById(
        recording.id,
      );

      expect(
        restored.audioMetadata!.sha256Checksum,
        expectedChecksum,
      );

      expect(
        await restartedStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('verification works after the source is deleted', () async {
      final recording = await saveRecording();

      await sourceFile.delete();

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          recording.id,
        ),
        isTrue,
      );
    });

    test('modifying one stored recording does not affect another', () async {
      final first = await saveRecording();
      final second = await saveRecording();

      final firstFile = await storedFile(first);

      await firstFile.writeAsBytes(
        [1, 2, 3],
        flush: true,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          first.id,
        ),
        isFalse,
      );

      expect(
        await recordingStorage.verifyRecordingIntegrity(
          second.id,
        ),
        isTrue,
      );
    });
  });
}
