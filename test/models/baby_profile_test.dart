import 'package:flutter_test/flutter_test.dart';
import 'package:fetal_monitoring_app_new/models/baby_profile.dart';

void main() {
  group('BabyProfile', () {
    test('Creates a baby profile with a unique identifier', () {
      final baby = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
      );

      expect(baby.id, isNotEmpty);
      expect(baby.pregnancyId, 'pregnancy_test_001');
      expect(baby.label, 'Baby A');
      expect(baby.nickname, isEmpty);
      expect(baby.isArchived, isFalse);
    });

    test('Different babies receive different identifiers', () {
      final babyA = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
      );

      final babyB = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby B',
      );

      expect(babyA.id, isNot(babyB.id));
      expect(babyA.pregnancyId, babyB.pregnancyId);
    });

    test('Display name uses nickname when available', () {
      final baby = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
        nickname: 'Peanut',
      );

      expect(baby.displayName, 'Peanut');
      expect(baby.hasNickname, isTrue);
    });

    test('Display name uses label without a nickname', () {
      final baby = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
      );

      expect(baby.displayName, 'Baby A');
      expect(baby.hasNickname, isFalse);
    });

    test('Updating a nickname preserves the original identifiers', () {
      final original = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
        nickname: 'Peanut',
      );

      final updated = original.copyWith(
        nickname: 'Little Bean',
      );

      expect(updated.id, original.id);
      expect(updated.pregnancyId, original.pregnancyId);
      expect(updated.createdAt, original.createdAt);
      expect(updated.nickname, 'Little Bean');
      expect(original.nickname, 'Peanut');
    });

    test('Archiving a baby preserves their information', () {
      final original = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
        nickname: 'Peanut',
      );

      final archived = original.copyWith(
        isArchived: true,
      );

      expect(archived.isArchived, isTrue);
      expect(archived.id, original.id);
      expect(archived.nickname, original.nickname);
      expect(original.isArchived, isFalse);
    });

    test('Baby profile survives JSON serialization', () {
      final original = BabyProfile.create(
        pregnancyId: 'pregnancy_test_001',
        label: 'Baby A',
        nickname: 'Peanut',
      );

      final restored = BabyProfile.fromJson(
        original.toJson(),
      );

      expect(restored.id, original.id);
      expect(restored.pregnancyId, original.pregnancyId);
      expect(restored.label, original.label);
      expect(restored.nickname, original.nickname);
      expect(restored.createdAt, original.createdAt);
      expect(restored.updatedAt, original.updatedAt);
      expect(restored.isArchived, original.isArchived);
    });
  });
}
