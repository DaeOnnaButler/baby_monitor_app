import 'dart:io';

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

  final recordingDate = DateTime.utc(2026, 12, 8);

  final originalBytes = List<int>.generate(
    4096,
    (index) => index % 256,
  );

  Future<File> createSource(String fileName) async {
    final file = File(
      '${temporaryDirectory.path}/$fileName',
    );

    await file.writeAsBytes(
      originalBytes,
      flush: true,
    );

    return file;
  }

  Future<AudioRecording> saveSource(
    File source, {
    AudioMetadata? metadata,
  }) {
    return recordingStorage.saveRecording(
      sourcePath: source.path,
      createdAt: recordingDate,
      duration: const Duration(seconds: 30),
      name: 'Original audio test',
      audioMetadata: metadata,
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'soundscope_original_audio_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(
      temporaryDirectory,
    );

    recordingStorage = RecordingStorageService.forTesting(
      appDirectory: temporaryDirectory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(
        recursive: true,
      );
    }
  });

  group('Original audio format preservation', () {
    final formats = <String, String>{
      'original.wav': 'wav',
      'original.m4a': 'm4a',
      'original.aac': 'aac',
      'original.mp3': 'mp3',
      'original.flac': 'flac',
      'original.ogg': 'ogg',
      'original.opus': 'opus',
      'original.caf': 'caf',
      'original.aiff': 'aiff',
      'original.pcm': 'pcm',
      'original.WAV': 'wav',
      'original.FlAc': 'flac',
      'original.wave': 'wav',
      'original.aif': 'aiff',
      'original.xyz': 'bin',
      'original': 'bin',
    };

    for (final entry in formats.entries) {
      test(
        'preserves ${entry.key} as .${entry.value}',
        () async {
          final source = await createSource(
            entry.key,
          );

          final recording = await saveSource(source);

          expect(
            recording.fileName,
            '${recording.id}.${entry.value}',
          );

          final path = await recordingStorage.getRecordingPath(
            recording,
          );

          final storedFile = File(path);

          expect(
            await storedFile.exists(),
            isTrue,
          );

          expect(
            await storedFile.readAsBytes(),
            originalBytes,
          );

          expect(
            await source.readAsBytes(),
            originalBytes,
          );
        },
      );
    }
  });

  group('Original audio integrity', () {
    test('preserves the original file size', () async {
      final source = await createSource('original.wav');

      final recording = await saveSource(source);

      final path = await recordingStorage.getRecordingPath(
        recording,
      );

      expect(
        await File(path).length(),
        await source.length(),
      );
    });

    test('stored audio is independent of the source file', () async {
      final source = await createSource('original.wav');

      final recording = await saveSource(source);

      await source.delete();

      final path = await recordingStorage.getRecordingPath(
        recording,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    test('saving does not modify the original source', () async {
      final source = await createSource('original.mp3');

      final before = await source.readAsBytes();

      await saveSource(source);

      expect(
        await source.readAsBytes(),
        before,
      );
    });

    test('preserves different formats simultaneously', () async {
      final wav = await saveSource(
        await createSource('original.wav'),
      );

      final mp3 = await saveSource(
        await createSource('original.mp3'),
      );

      final flac = await saveSource(
        await createSource('original.flac'),
      );

      final recordings = await recordingStorage.getRecordings();

      expect(recordings.length, 3);

      expect(wav.fileName, endsWith('.wav'));
      expect(mp3.fileName, endsWith('.mp3'));
      expect(flac.fileName, endsWith('.flac'));

      expect(
        recordings.map((item) => item.id).toSet().length,
        3,
      );
    });

    test('saving the same source creates independent recordings', () async {
      final source = await createSource('original.wav');

      final first = await saveSource(source);
      final second = await saveSource(source);

      expect(first.id, isNot(second.id));

      expect(
        first.fileName,
        isNot(second.fileName),
      );

      final firstPath = await recordingStorage.getRecordingPath(first);

      final secondPath = await recordingStorage.getRecordingPath(second);

      expect(
        await File(firstPath).readAsBytes(),
        originalBytes,
      );

      expect(
        await File(secondPath).readAsBytes(),
        originalBytes,
      );
    });

    test('rejects an empty source file', () async {
      final source = File(
        '${temporaryDirectory.path}/empty.wav',
      );

      await source.create();

      await expectLater(
        saveSource(source),
        throwsA(isA<FileSystemException>()),
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });

    test('rejects a missing source file', () async {
      final source = File(
        '${temporaryDirectory.path}/missing.wav',
      );

      await expectLater(
        saveSource(source),
        throwsA(isA<FileSystemException>()),
      );

      expect(
        await recordingStorage.getRecordings(),
        isEmpty,
      );
    });
  });

  group('Metadata and file format independence', () {
    test('filename does not establish verified audio format', () async {
      final source = await createSource('original.wav');

      final recording = await saveSource(
        source,
        metadata: AudioMetadata(
          source: AudioSource.synthetic,
          originalFileName: 'original.wav',
        ),
      );

      expect(recording.fileName, endsWith('.wav'));

      expect(
        recording.audioMetadata!.detectedFormat,
        AudioFormat.unknown,
      );

      expect(
        recording.audioMetadata!.hasKnownFormat,
        isFalse,
      );
    });

    test('preserves the supplied original filename', () async {
      final source = await createSource(
        'My Original Recording.WAV',
      );

      final recording = await saveSource(
        source,
        metadata: AudioMetadata(
          source: AudioSource.synthetic,
          originalFileName: 'My Original Recording.WAV',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        recording.id,
      );

      expect(restored.fileName, endsWith('.wav'));

      expect(
        restored.audioMetadata!.originalFileName,
        'My Original Recording.WAV',
      );
    });

    test('generates integrity metadata without inventing technical properties',
        () async {
      final source = await createSource('original.wav');

      final recording = await saveSource(source);

      expect(recording.audioMetadata, isNotNull);
      expect(recording.hasAudioMetadata, isTrue);

      final metadata = recording.audioMetadata!;

      expect(metadata.fileSizeBytes, originalBytes.length);
      expect(metadata.sha256Checksum,
          'c8f5d0341d54d951a71b136e6e2afcb14d11ed8489a7ae126a8fee0df6ecf193');
      expect(metadata.detectedFormat, AudioFormat.unknown);
      expect(metadata.source, AudioSource.unknown);
      expect(metadata.sampleRate, isNull);
      expect(metadata.numChannels, isNull);
      expect(metadata.bitsPerSample, isNull);
      expect(metadata.codec, isNull);
      expect(metadata.hasBeenInspected, isFalse);
    });

    test('requested or detected format does not rename source bytes', () async {
      final source = await createSource('original.mp3');

      final recording = await saveSource(
        source,
        metadata: AudioMetadata(
          detectedFormat: AudioFormat.wav,
        ),
      );

      expect(recording.fileName, endsWith('.mp3'));

      final path = await recordingStorage.getRecordingPath(
        recording,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });
  });

  group('Original file lifecycle', () {
    test('renaming a recording preserves its file extension', () async {
      final original = await saveSource(
        await createSource('original.wav'),
      );

      await recordingStorage.updateRecording(
        original.copyWith(
          name: 'Renamed recording',
        ),
      );

      final restored = await recordingStorage.getRecordingById(
        original.id,
      );

      expect(restored.name, 'Renamed recording');

      expect(
        restored.fileName,
        original.fileName,
      );

      final path = await recordingStorage.getRecordingPath(
        restored,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    test('pregnancy reassignment preserves original audio', () async {
      final original = await saveSource(
        await createSource('original.flac'),
      );

      final pregnancy = await pregnancyStorage.createPregnancy(
        expectedBabyCount: 1,
      );

      final assigned = await recordingStorage.assignRecording(
        recordingId: original.id,
        pregnancyId: pregnancy.id,
        babyIds: [pregnancy.babies.single.id],
      );

      expect(
        assigned.fileName,
        original.fileName,
      );

      await recordingStorage.unassignRecording(
        original.id,
      );

      final path = await recordingStorage.getRecordingPath(
        original,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    test('original file extension persists after restarting storage', () async {
      final original = await saveSource(
        await createSource('original.mp3'),
      );

      final restartedStorage = RecordingStorageService.forTesting(
        appDirectory: temporaryDirectory,
        pregnancyStorage: pregnancyStorage,
      );

      final restored = await restartedStorage.getRecordingById(
        original.id,
      );

      expect(
        restored.fileName,
        original.fileName,
      );

      final path = await restartedStorage.getRecordingPath(
        restored,
      );

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );
    });

    test('deleting a WAV recording removes its stored audio', () async {
      final source = await createSource('original.wav');

      final recording = await saveSource(source);

      final path = await recordingStorage.getRecordingPath(
        recording,
      );

      await recordingStorage.deleteRecording(
        recording,
      );

      expect(await File(path).exists(), isFalse);
      expect(await source.exists(), isTrue);
    });

    test('deleting one format preserves other recordings', () async {
      final wav = await saveSource(
        await createSource('original.wav'),
      );

      final mp3 = await saveSource(
        await createSource('original.mp3'),
      );

      await recordingStorage.deleteRecording(wav);

      final path = await recordingStorage.getRecordingPath(mp3);

      expect(
        await File(path).readAsBytes(),
        originalBytes,
      );

      final remaining = await recordingStorage.getRecordings();

      expect(remaining.length, 1);
      expect(remaining.single.id, mp3.id);
    });
  });
}
