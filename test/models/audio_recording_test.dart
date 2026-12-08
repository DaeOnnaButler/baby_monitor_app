import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/audio_recording.dart';

void main() {
  AudioRecording createRecording({
    String? pregnancyId,
    List<String> babyIds = const [],
  }) {
    return AudioRecording(
      id: 'recording-001',
      name: 'Test recording',
      fileName: 'recording-001.m4a',
      createdAt: DateTime.utc(2026, 12, 7),
      duration: const Duration(seconds: 30),
      notes: 'Test notes',
      isFavorite: true,
      pregnancyId: pregnancyId,
      babyIds: babyIds,
    );
  }

  group('AudioRecording', () {
    test('Creates an unassigned recording', () {
      final recording = createRecording();

      expect(recording.isUnassigned, isTrue);
      expect(recording.hasPregnancy, isFalse);
      expect(recording.hasBabyAssociations, isFalse);
      expect(recording.pregnancyId, isNull);
      expect(recording.babyIds, isEmpty);
    });

    test('Loads legacy recording metadata', () {
      final legacyJson = {
        'id': 'legacy-001',
        'name': 'Previous recording',
        'fileName': 'legacy-001.m4a',
        'createdAt': '2026-11-01T10:00:00.000Z',
        'durationMilliseconds': 15000,
        'notes': 'Original notes',
        'isFavorite': true,
      };

      final recording = AudioRecording.fromJson(
        legacyJson,
      );

      expect(recording.id, 'legacy-001');
      expect(recording.name, 'Previous recording');
      expect(recording.fileName, 'legacy-001.m4a');
      expect(recording.duration.inSeconds, 15);
      expect(recording.notes, 'Original notes');
      expect(recording.isFavorite, isTrue);
      expect(recording.isUnassigned, isTrue);
      expect(recording.babyIds, isEmpty);
    });

    test('Supports a pregnancy without baby associations', () {
      final recording = createRecording(
        pregnancyId: 'pregnancy-001',
      );

      expect(recording.hasPregnancy, isTrue);
      expect(recording.hasBabyAssociations, isFalse);
      expect(recording.isUnassigned, isFalse);
      expect(
        recording.belongsToPregnancy('pregnancy-001'),
        isTrue,
      );
    });

    test('Supports multiple baby associations', () {
      final recording = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-a', 'baby-b'],
      );

      expect(recording.hasBabyAssociations, isTrue);
      expect(recording.babyIds.length, 2);
      expect(recording.belongsToBaby('baby-a'), isTrue);
      expect(recording.belongsToBaby('baby-b'), isTrue);
      expect(recording.belongsToBaby('baby-c'), isFalse);
    });

    test('Removes duplicate baby identifiers', () {
      final recording = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-a', 'baby-a', 'baby-b'],
      );

      expect(recording.babyIds, ['baby-a', 'baby-b']);
    });

    test('Baby association lists are immutable', () {
      final original = ['baby-a'];

      final recording = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: original,
      );

      original.add('baby-b');

      expect(recording.babyIds, ['baby-a']);

      expect(
        () => recording.babyIds.add('baby-c'),
        throwsUnsupportedError,
      );
    });

    test('Rejects baby associations without a pregnancy', () {
      expect(
        () => createRecording(
          babyIds: ['baby-a'],
        ),
        throwsArgumentError,
      );
    });

    test('Rejects empty pregnancy identifiers', () {
      expect(
        () => createRecording(
          pregnancyId: ' ',
        ),
        throwsArgumentError,
      );
    });

    test('Rejects empty baby identifiers', () {
      expect(
        () => createRecording(
          pregnancyId: 'pregnancy-001',
          babyIds: ['baby-a', ' '],
        ),
        throwsArgumentError,
      );
    });

    test('Preserves associations through JSON serialization', () {
      final original = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-a', 'baby-b'],
      );

      final restored = AudioRecording.fromJson(
        original.toJson(),
      );

      expect(restored.toJson(), original.toJson());
    });

    test('Metadata changes preserve identity and associations', () {
      final original = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-a'],
      );

      final updated = original.copyWith(
        name: 'Updated recording',
        notes: 'Updated notes',
        isFavorite: false,
      );

      expect(updated.id, original.id);
      expect(updated.fileName, original.fileName);
      expect(updated.createdAt, original.createdAt);
      expect(updated.duration, original.duration);
      expect(updated.pregnancyId, original.pregnancyId);
      expect(updated.babyIds, original.babyIds);

      expect(updated.name, 'Updated recording');
      expect(updated.notes, 'Updated notes');
      expect(updated.isFavorite, isFalse);
    });

    test('Reassignment and unassignment clear old baby labels', () {
      final original = createRecording(
        pregnancyId: 'pregnancy-001',
        babyIds: ['baby-a'],
      );

      final reassigned = original.copyWith(
        pregnancyId: 'pregnancy-002',
      );

      expect(reassigned.pregnancyId, 'pregnancy-002');
      expect(reassigned.babyIds, isEmpty);

      final unassigned = original.copyWith(
        clearPregnancy: true,
      );

      expect(unassigned.isUnassigned, isTrue);
      expect(unassigned.babyIds, isEmpty);
      expect(unassigned.id, original.id);
      expect(unassigned.fileName, original.fileName);

      expect(original.pregnancyId, 'pregnancy-001');
      expect(original.babyIds, ['baby-a']);
    });
  });
}
